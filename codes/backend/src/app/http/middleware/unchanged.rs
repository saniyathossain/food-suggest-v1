//! `ETag` on public answers of the API, and an empty 304 when the reader already holds that answer. A phone then asks often and downloads
//! seldom. An answer that says nothing about being kept is somebody's own: it is marked so that no cache on its way keeps it. Weak (`W/`), because the same answer goes out in several compressions.
use crate::app::support::secrets::token_hash_of;
use axum::body::{to_bytes, Body};
use axum::extract::Request;
use axum::http::header::{CACHE_CONTROL, CONTENT_LENGTH, CONTENT_TYPE, ETAG, IF_NONE_MATCH};
use axum::http::{HeaderMap, HeaderValue, Method, StatusCode};
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};

const LIMIT: usize = 16 * 1024 * 1024;

fn is_public(headers: &HeaderMap) -> bool {
    headers.get(CACHE_CONTROL).and_then(|value| value.to_str().ok()).is_some_and(|value| value.starts_with("public"))
}

fn is_held(asked: Option<&HeaderValue>, tag: &str) -> bool {
    let Some(asked) = asked.and_then(|value| value.to_str().ok()) else { return false };
    let bare = |text: &str| text.trim().trim_start_matches("W/").to_owned();
    asked.trim() == "*" || asked.split(',').any(|one| bare(one) == bare(tag))
}

pub async fn unchanged(request: Request, next: Next) -> Response {
    let is_get = request.method() == Method::GET;
    let asked = request.headers().get(IF_NONE_MATCH).cloned();
    let mut response = next.run(request).await;
    response.headers_mut().entry(CACHE_CONTROL).or_insert(HeaderValue::from_static("private, no-store"));
    if !is_get || response.status() != StatusCode::OK || !is_public(response.headers()) || response.headers().contains_key(ETAG) {
        return response;
    }
    let (mut parts, body) = response.into_parts();
    let Ok(bytes) = to_bytes(body, LIMIT).await else {
        tracing::error!(what = "http.answer_too_long");
        return StatusCode::INTERNAL_SERVER_ERROR.into_response();
    };
    let tag = format!("W/\"{}\"", &token_hash_of(&bytes)[..32]);
    if let Ok(value) = HeaderValue::from_str(&tag) {
        parts.headers.insert(ETAG, value);
    }
    if !is_held(asked.as_ref(), &tag) {
        return Response::from_parts(parts, Body::from(bytes));
    }
    parts.status = StatusCode::NOT_MODIFIED;
    parts.headers.remove(CONTENT_LENGTH);
    parts.headers.remove(CONTENT_TYPE);
    Response::from_parts(parts, Body::empty())
}

#[cfg(test)]
mod tests {
    use super::unchanged;
    use axum::body::{to_bytes, Body};
    use axum::http::{Request, Response, StatusCode};
    use axum::middleware::from_fn;
    use axum::routing::get;
    use axum::Router;
    use tower::ServiceExt;

    async fn ask(path: &str, held: Option<&str>) -> Response<Body> {
        let app = Router::new()
            .route("/open", get(|| async { ([("cache-control", "public, max-age=60")], "rice") }))
            .route("/mine", get(|| async { "my plan" }))
            .layer(from_fn(unchanged));
        let mut request = Request::builder().uri(path);
        if let Some(held) = held {
            request = request.header("if-none-match", held);
        }
        app.oneshot(request.body(Body::empty()).expect("request")).await.expect("answer")
    }

    fn tag(response: &Response<Body>) -> Option<String> {
        response.headers().get("etag").map(|value| value.to_str().expect("text").to_owned())
    }

    #[tokio::test]
    async fn the_same_public_answer_is_not_sent_twice() {
        let first = ask("/open", None).await;
        let held = tag(&first).expect("tag");
        assert_eq!(to_bytes(first.into_body(), 99).await.expect("body"), "rice");
        let second = ask("/open", Some(&format!("\"other\", {held}"))).await;
        assert_eq!((second.status(), tag(&second)), (StatusCode::NOT_MODIFIED, Some(held)));
        assert!(second.headers().contains_key("cache-control"));
        assert!(to_bytes(second.into_body(), 99).await.expect("body").is_empty());
        assert_eq!(ask("/open", Some("\"other\"")).await.status(), StatusCode::OK);
    }

    #[tokio::test]
    async fn a_personal_answer_gets_no_tag_and_is_kept_by_no_cache() {
        let answer = ask("/mine", None).await;
        assert!(tag(&answer).is_none());
        assert_eq!(answer.headers()["cache-control"], "private, no-store");
    }
}
