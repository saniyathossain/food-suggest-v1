//! Places to fast in: the picker's list, and the bare positions from which a browser finds the nearest one by itself.
use crate::app::dtos::options::{OptionDto, OptionsPageDto, OptionsQuery};
use crate::app::enums::Locale;
use crate::app::exceptions::AppError;
use crate::app::models::place;
use crate::app::services::fast_place::{hint, FastPlace, Table, Wish};
use crate::app::services::CatalogIndex;
use crate::bootstrap::AppState;
use axum::extract::{Query, State};
use axum::http::header::CACHE_CONTROL;
use axum::http::HeaderName;
use axum::Json;
use serde::Deserialize;

const PLACES_CACHE: &str = "public, max-age=3600, stale-while-revalidate=86400";
const USUAL_PLACES: usize = 20;
const MOST_PLACES: usize = 50;
/// nobody types a longer name, and every word costs a search
const LONGEST_SEARCH: usize = 60;

type Cached<Body> = ([(HeaderName, &'static str); 1], Json<Body>);

/// The place a request names; None = it names none.
pub(crate) async fn chosen(state: &AppState, code: Option<&str>) -> Result<Option<place::Model>, AppError> {
    match code.map(str::trim).filter(|code| !code.is_empty()) {
        Some(code) => state.catalog.place(code).await?.map(Some).ok_or(AppError::NotFound("place")),
        None => Ok(None),
    }
}

/// The place to save with a person: one that exists, or none.
pub(crate) async fn checked(state: &AppState, code: Option<&str>) -> Result<Option<place::Model>, AppError> {
    match chosen(state, code).await {
        Err(AppError::NotFound(_)) => Err(AppError::field("place", "unknown place")),
        answer => answer,
    }
}

pub(crate) fn placed<'snapshot>(index: &CatalogIndex<'snapshot>, row: Option<&'snapshot place::Model>, wish: &Wish) -> Option<FastPlace<'snapshot>> {
    row.and_then(|row| FastPlace::new(index, row, wish))
}

/// The official rows of a place from one day to another; empty for a place without a table.
pub(crate) async fn table(state: &AppState, place: Option<&FastPlace<'_>>, from: &str, to: &str) -> Result<Table, AppError> {
    let Some(place) = place.filter(|item| item.has_table) else { return Ok(Table::new()) };
    Ok(state.catalog.fast_times(&place.row.code, from, to).await?.into_iter().map(|row| (row.day.clone(), row)).collect())
}

pub async fn list(State(state): State<AppState>, Query(query): Query<OptionsQuery>) -> Result<Cached<OptionsPageDto>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref(), state.config.app.locale));
    let option = |row: &place::Model| OptionDto { value: row.code.clone(), label: index.text(&row.name), hint: Some(hint(&index, row)) };
    if let Some(code) = query.value.as_deref().filter(|code| !code.is_empty()) {
        let items: Vec<OptionDto> = state.catalog.place(code).await?.iter().map(option).collect();
        let total = u32::try_from(items.len()).unwrap_or(0);
        return Ok(([(CACHE_CONTROL, PLACES_CACHE)], Json(OptionsPageDto { items, next_cursor: None, total })));
    }
    let typed: String = query.q.as_deref().unwrap_or_default().trim().to_lowercase().chars().take(LONGEST_SEARCH).collect();
    let limit = query.limit.unwrap_or(USUAL_PLACES).clamp(1, MOST_PLACES) as u64;
    let from = query.cursor.as_deref().and_then(|cursor| cursor.parse::<u32>().ok()).map_or(0, u64::from);
    let (rows, total) = state.catalog.places(&typed, from, limit).await?;
    let next = from + limit;
    let page = OptionsPageDto { items: rows.iter().map(option).collect(), next_cursor: (next < total).then(|| next.to_string()), total: u32::try_from(total).unwrap_or(u32::MAX) };
    Ok(([(CACHE_CONTROL, PLACES_CACHE)], Json(page)))
}

#[derive(Debug, Deserialize)]
pub struct DotsQuery {
    /// only the places on this clock, such as "Europe/London"
    pub zone: Option<String>,
}

/// `[code, latitude, longitude]` of every place. The browser looks for the nearest one itself, so nobody's position is sent here.
pub async fn dots(State(state): State<AppState>, Query(query): Query<DotsQuery>) -> Result<Cached<Vec<(String, f64, f64)>>, AppError> {
    let rows = state.catalog.place_dots(query.zone.as_deref().filter(|zone| !zone.is_empty())).await?;
    Ok(([(CACHE_CONTROL, PLACES_CACHE)], Json(rows)))
}
