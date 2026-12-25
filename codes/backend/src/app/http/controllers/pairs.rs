//! Food combinations: public, cursor-paged, cacheable. Thin: the snapshot does the reading.
use crate::app::dtos::pairs::{PairsPageDto, PairsQuery};
use crate::app::enums::Locale;
use crate::app::exceptions::AppError;
use crate::app::services::pairs;
use crate::bootstrap::AppState;
use axum::extract::{Query, State};
use axum::http::header::CACHE_CONTROL;
use axum::Json;

const PUBLIC_CACHE: &str = "public, max-age=60, stale-while-revalidate=600";

pub async fn list(State(state): State<AppState>, Query(query): Query<PairsQuery>) -> Result<([(axum::http::HeaderName, &'static str); 1], Json<PairsPageDto>), AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let locale = Locale::parse(query.lang.as_deref(), state.config.app.locale);
    Ok(([(CACHE_CONTROL, PUBLIC_CACHE)], Json(pairs::page(&snapshot, &query, locale)?)))
}
