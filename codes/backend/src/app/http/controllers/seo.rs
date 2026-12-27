//! robots.txt and sitemap.xml for crawlers (real files, never the SPA fallback).
use crate::app::exceptions::AppError;
use crate::app::services::seo;
use crate::bootstrap::AppState;
use axum::extract::State;
use axum::http::header::{CACHE_CONTROL, CONTENT_TYPE};
use axum::response::IntoResponse;

pub async fn robots(State(state): State<AppState>) -> impl IntoResponse {
    let body = seo::robots(&state.config.app.url, &state.config.seo);
    ([(CONTENT_TYPE, "text/plain; charset=utf-8"), (CACHE_CONTROL, "public, max-age=86400")], body)
}

pub async fn sitemap(State(state): State<AppState>) -> Result<impl IntoResponse, AppError> {
    let (snapshot, changed) = tokio::try_join!(state.catalog.snapshot(), state.catalog.changed_days())?;
    let body = seo::sitemap::xml(&snapshot, &state.config.app.url, &changed);
    Ok(([(CONTENT_TYPE, "application/xml; charset=utf-8"), (CACHE_CONTROL, "public, max-age=3600")], body))
}
