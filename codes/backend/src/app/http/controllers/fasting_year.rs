//! Fasting all year: the public calendar, and where and what a person fasts.
use crate::app::dtos::fasting_year::{FastCalendarDto, FastCalendarQuery, FastingChoiceDto, FastingChoiceInputDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{FastStance, Locale};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::fasting::{COUNTRY, TIMES_CACHE};
use crate::app::http::controllers::me::brands_for;
use crate::app::http::middleware::Viewer;
use crate::app::models::fast_time;
use crate::app::services::fast_calendar::Calendar;
use crate::app::services::fast_times::{self, Now};
use crate::app::services::{personal, CatalogIndex};
use crate::app::support::clock::{add_days, current_minute, days_between, today};
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::header::CACHE_CONTROL;
use axum::http::{HeaderName, StatusCode};
use axum::Json;
use std::collections::HashMap;

const USUAL_DAYS: i64 = 31;
const MOST_DAYS: i64 = 62;
/// how far from today a calendar may start: the lunar months known reach about this far
const FARTHEST: i64 = 1100;

fn start_day(from: Option<String>, day: &str) -> Result<String, AppError> {
    let Some(from) = from else { return Ok(day.to_owned()) };
    if add_days(&from, 0).as_ref() != Some(&from) {
        return Err(AppError::field("from", "enter the date (YYYY-MM-DD)"));
    }
    if days_between(day, &from).is_none_or(|days| days.abs() > FARTHEST) {
        return Err(AppError::field("from", "within three years of today"));
    }
    Ok(from)
}

async fn official(state: &AppState, district: Option<&str>, from: &str, to: &str) -> Result<HashMap<String, fast_time::Model>, AppError> {
    let Some(code) = district else { return Ok(HashMap::new()) };
    Ok(state.catalog.fast_times(code, from, to).await?.into_iter().map(|row| (row.day.clone(), row)).collect())
}

/// Lunar dates, fasts and times day by day. Without a district it carries no times.
pub async fn calendar(State(state): State<AppState>, Query(query): Query<FastCalendarQuery>) -> Result<([(HeaderName, &'static str); 1], Json<FastCalendarDto>), AppError> {
    let day = today();
    let from = start_day(query.from, &day)?;
    let length = query.days.unwrap_or(USUAL_DAYS);
    if !(1..=MOST_DAYS).contains(&length) {
        return Err(AppError::field("days", "1 to 62"));
    }
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref(), state.config.app.locale));
    let place = match query.district.as_deref().filter(|code| !code.is_empty()) {
        Some(code) => Some(fast_times::district(&index, code).ok_or(AppError::NotFound("district"))?),
        None => None,
    };
    let calendar = Calendar::new(&index, place.map_or(COUNTRY, |item| item.country_code.as_str()), place);
    let keep: Vec<&str> = query.keep.as_deref().unwrap_or_default().split(',').filter(|slug| !slug.is_empty()).collect();
    let days: Vec<String> = (0..length).filter_map(|offset| add_days(&from, offset)).collect();
    let kept = calendar.kept_days(&day, &keep);
    let code = place.map(|item| item.code.as_str());
    let last = |days: &[String]| days.last().cloned().unwrap_or_else(|| day.clone());
    let first_kept = kept.first().cloned().unwrap_or_else(|| day.clone());
    let (last_shown, last_kept) = (last(&days), last(&kept));
    let (table, near) = tokio::try_join!(official(&state, code, &from, &last_shown), official(&state, code, &first_kept, &last_kept))?;
    let view = FastCalendarDto {
        days: days.iter().map(|item| calendar.day(item, &table)).collect(),
        fasts: calendar.kinds(&day, query.madhab),
        next: calendar.next(&kept, &near, Now { today: &day, minute: current_minute() }),
        method: calendar.method(),
        district: place.map(|item| fast_times::district_dto(&index, item)),
        today: day.clone(),
    };
    Ok(([(CACHE_CONTROL, TIMES_CACHE)], Json(view)))
}

pub async fn choice(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Query(query): Query<LocaleQuery>) -> Result<Json<FastingChoiceDto>, AppError> {
    let person = state.profiles.one(viewer.id, id).await?;
    let brands = brands_for(&state, std::slice::from_ref(&person)).await?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref().or(Some(viewer.locale.as_str())), state.config.app.locale));
    let doctor_first = personal::doctor_first(&index, &person, &brands);
    Ok(Json(FastingChoiceDto { district: person.profile.district, madhab: person.profile.madhab, fasts: person.fasts, doctor_first }))
}

pub async fn choose(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Json(input): Json<FastingChoiceInputDto>) -> Result<StatusCode, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let district = input.district.filter(|code| !code.trim().is_empty());
    if district.as_ref().is_some_and(|code| !snapshot.districts.iter().any(|item| &item.code == code)) {
        return Err(AppError::field("district", "unknown district"));
    }
    let mut fasts = input.fasts;
    fasts.sort();
    fasts.dedup();
    let is_voluntary = |slug: &String| snapshot.fast_days.iter().any(|fast| fast.active && fast.stance == FastStance::Sunnah && &fast.slug == slug);
    if !fasts.iter().all(is_voluntary) {
        return Err(AppError::field("fasts", "unknown fast"));
    }
    state.profiles.save_fasting(viewer.id, id, district, input.madhab, &fasts).await?;
    Ok(StatusCode::NO_CONTENT)
}
