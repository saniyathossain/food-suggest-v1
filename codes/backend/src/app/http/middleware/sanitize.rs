//! The XSS filter in front of the API, and the size of what it reads: a JSON body is held in memory and taken apart before a handler sees it,
//! so its limits are here and not in the handlers.
use crate::app::exceptions::AppError;
use crate::app::support::sanitize::clean_json;
use axum::body::{to_bytes, Body};
use axum::extract::Request;
use axum::http::header::{CONTENT_LENGTH, CONTENT_TYPE};
use axum::http::{HeaderMap, Method};
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};
use std::time::Duration;
use tokio::sync::Semaphore;
use tokio::time::timeout;

/// The most any form of the app sends; a long article is a tenth of it.
const LIMIT: usize = 256 * 1024;
/// A file of rules, medicines or times (routes set tighter ones). Read only after the admin has been let in.
const FILE_LIMIT: usize = 7 * 1024 * 1024;
/// Up to here a body waits for nobody, so somebody who sends long ones cannot keep others from signing in.
const SMALL: usize = 16 * 1024;
/// Longer ones are read a few at a time.
static LONG_BODIES: Semaphore = Semaphore::const_new(24);
static FILES: Semaphore = Semaphore::const_new(2);
const PATIENCE: Duration = Duration::from_secs(15);
const FILE_PATIENCE: Duration = Duration::from_secs(120);

/// The admin's imports: `sanitize_file` on the route itself reads them, behind the check of who asks.
fn is_file(path: &str) -> bool {
    path.starts_with("/api/v1/admin/") && path.ends_with("/import")
}

/// Whether axum's `Json` would read it: any case, any `+json`.
fn is_json(headers: &HeaderMap) -> bool {
    let kind = headers.get(CONTENT_TYPE).and_then(|value| value.to_str().ok()).unwrap_or_default();
    let kind = kind.split(';').next().unwrap_or_default().trim().to_ascii_lowercase();
    kind.strip_prefix("application/").is_some_and(|kind| kind == "json" || kind.ends_with("+json"))
}

fn length(headers: &HeaderMap) -> Option<usize> {
    headers.get(CONTENT_LENGTH)?.to_str().ok()?.parse().ok()
}

/// A JSON body sent with POST, PUT, PATCH or DELETE has every string cleaned (see support/sanitize.rs) before a handler reads it. Bodies that are not
/// JSON (uploads) and bodies that do not parse pass through untouched; the handler answers the second with its usual 400.
pub async fn sanitize_json(request: Request, next: Next) -> Response {
    let writes = matches!(*request.method(), Method::POST | Method::PUT | Method::PATCH | Method::DELETE);
    if !writes || !is_json(request.headers()) || is_file(request.uri().path()) {
        return next.run(request).await;
    }
    let request = match cleaned(request, LIMIT, &LONG_BODIES, PATIENCE).await {
        Ok(request) => request,
        Err(refusal) => return refusal.into_response(),
    };
    next.run(request).await
}

/// The same for a file an admin brings in.
pub async fn sanitize_file(request: Request, next: Next) -> Response {
    match cleaned(request, FILE_LIMIT, &FILES, FILE_PATIENCE).await {
        Ok(request) => next.run(request).await,
        Err(refusal) => refusal.into_response(),
    }
}

async fn cleaned(request: Request, limit: usize, turns: &Semaphore, patience: Duration) -> Result<Request, AppError> {
    let said = length(request.headers());
    if said.is_some_and(|length| length > limit) {
        return Err(AppError::TooLong);
    }
    let read = async {
        let _turn = if said.is_some_and(|length| length <= SMALL) { None } else { turns.acquire().await.ok() };
        let (mut parts, body) = request.into_parts();
        let bytes = to_bytes(body, limit).await.map_err(|_| AppError::TooLong)?;
        let cleaned = match serde_json::from_slice::<serde_json::Value>(&bytes) {
            Ok(mut value) => {
                clean_json(&mut value, false);
                serde_json::to_vec(&value).map(Into::into).unwrap_or(bytes)
            }
            Err(_) => bytes,
        };
        parts.headers.remove(CONTENT_LENGTH);
        Ok(Request::from_parts(parts, Body::from(cleaned)))
    };
    timeout(patience, read).await.unwrap_or(Err(AppError::TooSlow))
}

#[cfg(test)]
mod tests {
    use super::{sanitize_file, sanitize_json, LIMIT};
    use axum::body::{to_bytes, Body};
    use axum::http::{Request, StatusCode};
    use axum::middleware::from_fn;
    use axum::routing::post;
    use axum::{Json, Router};
    use serde_json::{json, Value};
    use tower::ServiceExt;

    async fn send(path: &str, kind: &str, body: String) -> (StatusCode, String) {
        let echo = || post(|Json(input): Json<Value>| async move { input["name"].as_str().unwrap_or("none").to_owned() });
        let app = Router::new().route("/api/v1/a", echo()).route("/api/v1/admin/x/import", echo().layer(from_fn(sanitize_file))).layer(from_fn(sanitize_json));
        let request = Request::post(path).header("content-type", kind).header("content-length", body.len()).body(Body::from(body)).expect("request");
        let answer = app.oneshot(request).await.expect("answer");
        let status = answer.status();
        (status, String::from_utf8_lossy(&to_bytes(answer.into_body(), 1 << 20).await.expect("body")).into_owned())
    }

    #[tokio::test]
    async fn every_way_to_say_json_is_cleaned() {
        for kind in ["application/json", "Application/JSON", "application/json; charset=utf-8", "application/vnd.x+json", "application/ld+JSON"] {
            let body = json!({ "name": "<img src=x onerror=alert(1)>rice" }).to_string();
            assert_eq!(send("/api/v1/a", kind, body).await, (StatusCode::OK, "rice".to_owned()), "{kind}");
        }
    }

    #[tokio::test]
    async fn a_long_body_is_refused_but_an_import_is_read_and_cleaned() {
        let long = json!({ "name": "<b>rice", "more": "x".repeat(LIMIT) }).to_string();
        let (status, said) = send("/api/v1/a", "application/json", long.clone()).await;
        assert_eq!(status, StatusCode::PAYLOAD_TOO_LARGE);
        assert!(said.contains("too_long"), "{said}");
        assert_eq!(send("/api/v1/admin/x/import", "application/json", long).await, (StatusCode::OK, "rice".to_owned()));
    }

    #[tokio::test]
    async fn a_body_that_lies_about_its_length_is_still_cut() {
        let app = Router::new().route("/api/v1/a", post(|| async { "read" })).layer(from_fn(sanitize_json));
        let request = Request::post("/api/v1/a").header("content-type", "application/json").body(Body::from(vec![b' '; LIMIT + 1])).expect("request");
        assert_eq!(app.oneshot(request).await.expect("answer").status(), StatusCode::PAYLOAD_TOO_LARGE);
    }
}
