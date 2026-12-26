use crate::app::http::controllers::page;
use crate::bootstrap::AppState;
use axum::http::header::{CACHE_CONTROL, CONTENT_TYPE};
use axum::http::HeaderValue;
use axum::response::Response;
use axum::routing::get;
use axum::Router;
use std::path::Path;
use tower::ServiceBuilder;
use tower_http::services::ServeDir;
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

/// The built React app: hashed assets cached forever and sent as the build packed them (`.br`, `.gz` beside each file); any address that is
/// not a file gets the shell (controllers/page.rs).
pub fn router(state: &AppState) -> Router<AppState> {
    let root = Path::new(&state.config.app.web_root);
    let assets = ServiceBuilder::new()
        .layer(SetResponseHeaderLayer::overriding(CACHE_CONTROL, HeaderValue::from_static("public, max-age=31536000, immutable")))
        .service(ServeDir::new(root.join("assets")).precompressed_br().precompressed_gzip());
    let shell = get(page::show).with_state(state.clone());
    let pages: Router = Router::new()
        .fallback_service(ServeDir::new(root).append_index_html_on_directories(false).fallback(shell))
        .layer(axum::middleware::map_response(cache_policy));
    Router::new().nest_service("/assets", assets).fallback_service(pages)
}
