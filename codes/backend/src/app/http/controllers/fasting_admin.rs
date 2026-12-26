//! Admin: the moon (first days of the lunar months), the kinds of fast, and what the schools of law say about them.
use crate::app::dtos::fasting::FastSeasonPatchDto;
use crate::app::dtos::fasting_year::{FastDayAdminDto, FastDayInputDto, FastNoteAdminDto, HijriMonthDto};
use crate::app::enums::{FastKind, Locale, Madhab, Role, SeasonStatus};
use crate::app::exceptions::AppError;
use crate::app::http::middleware::AdminActor;
use crate::app::models::{fast_day, fast_day_note, hijri_month};
use crate::app::services::fast_calendar::months_of;
use crate::app::services::{hijri, CatalogIndex};
use crate::app::support::clock::today;
use crate::app::support::i18n::LocalizedText;
use crate::bootstrap::AppState;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::{Extension, Json};
use serde_json::{json, Value};

const LONGEST_NAME: usize = 120;

fn month_dto(month: &hijri_month::Model) -> HijriMonthDto {
    HijriMonthDto { id: month.id, country: month.country_code.clone(), year: month.year, month: month.month, first_day: month.first_day.clone(), status: month.status }
}

pub async fn months(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<HijriMonthDto>>, AppError> {
    actor.require(Role::Editor)?;
    Ok(Json(state.catalog.snapshot().await?.hijri_months.iter().map(month_dto).collect()))
}

/// Saves a month's real first day with everything that moves along: its expected neighbours, and Ramadan's season.
pub(crate) async fn move_month(state: &AppState, actor: &AdminActor, id: i32, first_day: &str, status: SeasonStatus) -> Result<(), AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let before = snapshot.hijri_months.iter().find(|month| month.id == id).ok_or(AppError::NotFound("month"))?;
    let months = months_of(&snapshot.hijri_months, &before.country_code);
    let changed = hijri::correct(&months, id, first_day, status)?;
    let seasons = hijri::seasons_after(&changed, &months, &snapshot.fast_seasons);
    let moved = changed.len();
    state.catalog.save_months(changed, seasons).await?;
    let subject = format!("{} {}-{:02}", before.country_code, before.year, before.month);
    state.accounts.audit(actor.user_id, "fasting.month_changed", &subject, json!({ "from": before.first_day, "to": first_day, "status": status, "months": moved })).await;
    Ok(())
}

pub async fn update_month(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<FastSeasonPatchDto>) -> Result<Json<Vec<HijriMonthDto>>, AppError> {
    actor.require(Role::Admin)?;
    move_month(&state, &actor, id, &input.first_day, input.status).await?;
    Ok(Json(state.catalog.snapshot().await?.hijri_months.iter().map(month_dto).collect()))
}

fn both(value: &Value) -> LocalizedText {
    let text = |lang: &str| value.get(lang).and_then(Value::as_str).unwrap_or_default().to_owned();
    LocalizedText { en: text("en"), bn: text("bn") }
}

pub async fn fast_days(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<FastDayAdminDto>>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let notes = |slug: &str| {
        let own = snapshot.fast_day_notes.iter().filter(|row| row.fast_slug == slug);
        own.map(|row| FastNoteAdminDto { madhab: row.madhab, note: both(&row.note), active: row.active, reviewed_by: row.reviewed_by.clone() }).collect()
    };
    let rows = snapshot.fast_days.iter().map(|row| FastDayAdminDto {
        slug: row.slug.clone(),
        fields: FastDayInputDto {
            kind: row.kind,
            weekday: row.weekday,
            month: row.month,
            first: row.first,
            last: row.last,
            pick: row.pick,
            stance: row.stance,
            name: both(&row.name),
            reason: both(&row.reason),
            source_key: snapshot.sources.iter().find(|source| Some(source.id) == row.source_id).map(|source| source.key.clone()),
            active: row.active,
            sort: row.sort,
        },
        source: index.source(row.source_id),
        notes: notes(&row.slug),
    });
    Ok(Json(rows.collect()))
}

fn check_slug(slug: &str) -> Result<(), AppError> {
    let is_word = |part: &str| !part.is_empty() && part.bytes().all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit());
    if slug.len() <= 40 && slug.split('-').all(is_word) { Ok(()) } else { Err(AppError::field("slug", "small letters, digits and single dashes, 40 at most")) }
}

/// The days a fast falls on make sense: a weekday, or a stretch of a lunar month.
fn check_days(input: &FastDayInputDto) -> Result<(), AppError> {
    let within = |value: Option<i16>, low: i16, high: i16| value.is_none_or(|number| (low..=high).contains(&number));
    if input.kind == FastKind::Weekly {
        return if input.weekday.is_some() && within(input.weekday, 0, 6) { Ok(()) } else { Err(AppError::field("weekday", "choose a day of the week")) };
    }
    if !within(input.month, 1, 12) {
        return Err(AppError::field("month", "1 to 12, or every month"));
    }
    let (Some(first), Some(last)) = (input.first, input.last) else { return Err(AppError::field("first", "enter the first and the last day")) };
    if !(1 <= first && first <= last && last <= 30) {
        return Err(AppError::field("first", "1 to 30, the first day not after the last"));
    }
    if !within(input.pick, 1, last - first + 1) {
        return Err(AppError::field("pick", "not more than the days there are"));
    }
    Ok(())
}

/// Create a kind of fast or change one. Nothing is deleted: a fast that is not wanted is switched off.
pub async fn save_fast_day(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(slug): Path<String>, Json(input): Json<FastDayInputDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Admin)?;
    check_slug(&slug)?;
    check_days(&input)?;
    if [&input.name, &input.reason].iter().any(|text| text.en.trim().is_empty() || text.bn.trim().is_empty()) {
        return Err(AppError::field("name", "name and reason in both languages"));
    }
    let snapshot = state.catalog.snapshot().await?;
    let source_id = match input.source_key.as_deref().filter(|key| !key.is_empty()) {
        Some(key) => Some(snapshot.sources.iter().find(|source| source.key == key).ok_or_else(|| AppError::field("source_key", "unknown source"))?.id),
        None => None,
    };
    let is_lunar = input.kind == FastKind::Lunar;
    let lunar = |value: Option<i16>| value.filter(|_| is_lunar);
    let fast = fast_day::Model {
        slug: slug.clone(),
        kind: input.kind,
        weekday: input.weekday.filter(|_| !is_lunar),
        month: lunar(input.month),
        first: lunar(input.first),
        last: lunar(input.last),
        pick: lunar(input.pick),
        stance: input.stance,
        name: input.name.to_json(),
        reason: input.reason.to_json(),
        source_id,
        active: input.active,
        sort: input.sort,
    };
    state.catalog.save_fast_day(fast).await?;
    state.accounts.audit(actor.user_id, "fasting.fast_saved", &slug, json!({ "active": input.active, "stance": input.stance })).await;
    Ok(StatusCode::NO_CONTENT)
}

/// What a school says about a fast. It is shown only with the name of the scholar who read it.
pub async fn save_note(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path((slug, madhab)): Path<(String, Madhab)>, Json(input): Json<FastNoteAdminDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Admin)?;
    if !state.catalog.snapshot().await?.fast_days.iter().any(|fast| fast.slug == slug) {
        return Err(AppError::NotFound("fast"));
    }
    let scholar = input.reviewed_by.map(|name| name.trim().chars().take(LONGEST_NAME).collect::<String>()).filter(|name| !name.is_empty());
    if input.active && scholar.is_none() {
        return Err(AppError::field("reviewed_by", "enter the name of the scholar who read it"));
    }
    if input.active && (input.note.en.trim().is_empty() || input.note.bn.trim().is_empty()) {
        return Err(AppError::field("note", "the note in both languages"));
    }
    let reviewed_on = scholar.as_ref().map(|_| today());
    state.catalog.save_fast_note(fast_day_note::Model { fast_slug: slug.clone(), madhab, note: input.note.to_json(), active: input.active, reviewed_by: scholar.clone(), reviewed_on }).await?;
    state.accounts.audit(actor.user_id, "fasting.note_saved", &slug, json!({ "madhab": madhab, "active": input.active, "scholar": scholar })).await;
    Ok(StatusCode::NO_CONTENT)
}
