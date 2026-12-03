use axum::http::header::{CACHE_CONTROL, CONTENT_TYPE};
use axum::http::HeaderValue;
use axum::response::Response;
use axum::Router;
use std::path::Path;
use tower::ServiceBuilder;
use tower_http::services::{ServeDir, ServeFile};
use tower_http::set_header::SetResponseHeaderLayer;

const PAGE_CACHE: &str = "no-cache";
/// Unhashed files at the root (favicon, theme.js): revalidated at most hourly, and served stale while the new copy is fetched.
const FILE_CACHE: &str = "public, max-age=3600, stale-while-revalidate=86400";

/// The page shell is always revalidated (a deploy changes the hashed file names it points at); any other root file is cacheable.
async fn cache_policy(mut response: Response) -> Response {
    let is_page = response.headers().get(CONTENT_TYPE).and_then(|value| value.to_str().ok()).is_some_and(|kind| kind.starts_with("text/html"));
    response.headers_mut().insert(CACHE_CONTROL, HeaderValue::from_static(if is_page { PAGE_CACHE } else { FILE_CACHE }));
    response
}

/// The built React app: hashed assets cached forever, everything else falls back to index.html (SPA).
pub fn router<State: Clone + Send + Sync + 'static>(web_root: &str) -> Router<State> {
    let root = Path::new(web_root);
    let assets = ServiceBuilder::new()
        .layer(SetResponseHeaderLayer::overriding(CACHE_CONTROL, HeaderValue::from_static("public, max-age=31536000, immutable")))
        .service(ServeDir::new(root.join("assets")));
    let pages: Router = Router::new()
        .fallback_service(ServeDir::new(root).fallback(ServeFile::new(root.join("index.html"))))
        .layer(axum::middleware::map_response(cache_policy));
    Router::new().nest_service("/assets", assets).fallback_service(pages)
}
