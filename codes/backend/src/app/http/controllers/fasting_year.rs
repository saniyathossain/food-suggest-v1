//! Fasting all year: the public calendar, and where and what a person fasts.
use crate::app::dtos::fasting_year::{FastCalendarDto, FastCalendarQuery, FastingChoiceDto, FastingChoiceInputDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{FastStance, Locale};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::fasting::{COUNTRY, TIMES_CACHE};
use crate::app::http::controllers::me::brands_for;
use crate::app::http::controllers::places::{checked, chosen, placed, table};
use crate::app::http::middleware::Viewer;
use crate::app::repositories::FastingFields;
use crate::app::services::fast_calendar::Calendar;
use crate::app::services::fast_place::{method_dto, offered, FastPlace, Wish};
use crate::app::services::fast_times::Now;
use crate::app::services::{personal, CatalogIndex};
use crate::app::support::clock::{add_days, days_between};
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::header::CACHE_CONTROL;
use axum::http::{HeaderName, StatusCode};
use axum::Json;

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

/// Lunar dates, fasts and times day by day. Without a place it carries no times.
pub async fn calendar(State(state): State<AppState>, Query(query): Query<FastCalendarQuery>) -> Result<([(HeaderName, &'static str); 1], Json<FastCalendarDto>), AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref(), state.config.app.locale));
    let row = chosen(&state, query.place.as_deref()).await?;
    let place = placed(&index, row.as_ref(), &Wish { method: query.method, night: query.night });
    let now = Now::of(place.as_ref());
    let from = start_day(query.from, &now.today)?;
    let length = query.days.unwrap_or(USUAL_DAYS);
    if !(1..=MOST_DAYS).contains(&length) {
        return Err(AppError::field("days", "1 to 62"));
    }
    let calendar = Calendar::new(&index, COUNTRY, place.as_ref());
    let keep: Vec<&str> = query.keep.as_deref().unwrap_or_default().split(',').filter(|slug| !slug.is_empty()).collect();
    let days: Vec<String> = (0..length).filter_map(|offset| add_days(&from, offset)).collect();
    let kept = calendar.kept_days(&now.today, &keep);
    let first = |days: &[String]| days.first().cloned().unwrap_or_else(|| now.today.clone());
    let last = |days: &[String]| days.last().cloned().unwrap_or_else(|| now.today.clone());
    let (last_shown, first_kept, last_kept) = (last(&days), first(&kept), last(&kept));
    let (shown, near) = tokio::try_join!(table(&state, place.as_ref(), &from, &last_shown), table(&state, place.as_ref(), &first_kept, &last_kept))?;
    let country = row.as_ref().map_or(COUNTRY, |item| item.country_code.as_str());
    let view = FastCalendarDto {
        days: days.iter().map(|item| calendar.day(item, &shown)).collect(),
        fasts: calendar.kinds(&now.today, query.madhab),
        next: calendar.next(&kept, &near, &now),
        method: calendar.method(),
        methods: offered(&index, country).into_iter().map(|item| method_dto(&index, item)).collect(),
        night: place.as_ref().and_then(FastPlace::night),
        place: place.as_ref().map(|item| item.dto(&index)),
        today: now.today,
    };
    Ok(([(CACHE_CONTROL, TIMES_CACHE)], Json(view)))
}

pub async fn choice(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Query(query): Query<LocaleQuery>) -> Result<Json<FastingChoiceDto>, AppError> {
    let person = state.profiles.one(viewer.id, id).await?;
    let brands = brands_for(&state, std::slice::from_ref(&person)).await?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref().or(Some(viewer.locale.as_str())), state.config.app.locale));
    let doctor_first = personal::doctor_first(&index, &person, &brands);
    let profile = person.profile;
    Ok(Json(FastingChoiceDto { place: profile.place, method: profile.time_method, night: profile.night_rule, madhab: profile.madhab, fasts: person.fasts, doctor_first }))
}

pub async fn choose(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Json(input): Json<FastingChoiceInputDto>) -> Result<StatusCode, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let place = checked(&state, input.place.as_deref()).await?;
    let method = input.method.filter(|slug| !slug.is_empty());
    let index = CatalogIndex::new(&snapshot, state.config.app.locale);
    let choices = place.as_ref().map(|item| offered(&index, &item.country_code)).unwrap_or_default();
    if method.as_ref().is_some_and(|slug| !choices.iter().any(|item| &item.slug == slug)) {
        return Err(AppError::field("method", "not a method for this place"));
    }
    let mut fasts = input.fasts;
    fasts.sort();
    fasts.dedup();
    let is_voluntary = |slug: &String| snapshot.fast_days.iter().any(|fast| fast.active && fast.stance == FastStance::Sunnah && &fast.slug == slug);
    if !fasts.iter().all(is_voluntary) {
        return Err(AppError::field("fasts", "unknown fast"));
    }
    state.profiles.save_fasting(viewer.id, id, FastingFields { place: place.map(|item| item.code), method, night: input.night, madhab: input.madhab, fasts }).await?;
    Ok(StatusCode::NO_CONTENT)
}
