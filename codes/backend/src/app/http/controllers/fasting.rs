//! Sehri and iftar times by place (public), and the season's real first day and official table (admin).
use crate::app::dtos::fasting::{FastSeasonAdminDto, FastSeasonPatchDto, FastTimesImportDto, FastTimesImportResultDto, FastingDto, FastingQuery};
use crate::app::dtos::plan::PlanDto;
use crate::app::enums::{Locale, Role};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::fasting_admin::move_month;
use crate::app::http::controllers::places::{chosen, placed, table};
use crate::app::http::middleware::AdminActor;
use crate::app::models::{fast_time, hijri_month, place};
use crate::app::services::fast_place::Wish;
use crate::app::services::fast_times::{self, Now, Season};
use crate::app::services::hijri::RAMADAN;
use crate::app::services::{fast_import, fast_menu, CatalogIndex};
use crate::app::support::clock::today;
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::header::CACHE_CONTROL;
use axum::http::HeaderName;
use axum::{Extension, Json};
use serde_json::json;
use std::collections::HashMap;

/// a corrected time must reach people within the minute, so an older answer is never served while a new one loads
pub(crate) const TIMES_CACHE: &str = "public, max-age=60";
/// the country with published times, and the calendar of whoever has chosen no place
pub(crate) const COUNTRY: &str = "BD";
const MOST_BYTES: usize = 1_000_000;
const MOST_ISSUES: usize = 100;

type Cached<Body> = ([(HeaderName, &'static str); 1], Json<Body>);

/// The fast that is on or comes next (null when none is known). Without a place it carries no times.
pub async fn show(State(state): State<AppState>, Query(query): Query<FastingQuery>) -> Result<Cached<Option<FastingDto>>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::parse(query.lang.as_deref(), state.config.app.locale));
    let row = chosen(&state, query.place.as_deref()).await?;
    let place = placed(&index, row.as_ref(), &Wish { method: query.method, night: query.night });
    let now = Now::of(place.as_ref());
    let Some(season) = fast_times::current(&index, row.as_ref().map_or(COUNTRY, |item| item.country_code.as_str()), &now.today) else {
        return Ok(([(CACHE_CONTROL, TIMES_CACHE)], Json(None)));
    };
    let table = table(&state, place.as_ref(), &season.season.first_day, &season.last_day).await?;
    Ok(([(CACHE_CONTROL, TIMES_CACHE)], Json(Some(fast_times::view(&index, &season, place.as_ref(), &table, &now)))))
}

/// Sets a plan that follows a fasting mode on the season's calendar: the next sehri and iftar of its place, and which meals of the
/// menus come next. Any other mode stays as it is; without a place there are no times.
pub(crate) async fn follow_season(state: &AppState, index: &CatalogIndex<'_>, row: Option<&place::Model>, wish: &Wish, plan: &mut PlanDto) -> Result<(), AppError> {
    let Some(mode) = plan.mode.as_mut() else { return Ok(()) };
    let place = placed(index, row, wish);
    let now = Now::of(place.as_ref());
    let country = row.map_or(plan.profile.country.as_str(), |item| item.country_code.as_str());
    let Some(season) = fast_times::current(index, country, &now.today).filter(|season| season.mode.slug == mode.brief.slug) else { return Ok(()) };
    let table = table(state, place.as_ref(), &season.season.first_day, &season.last_day).await?;
    fast_times::fill(mode, &fast_times::upcoming(&season, place.as_ref(), &table, &now), &now.today);
    if let Some(menu) = plan.menu.as_mut() {
        let times = place.as_ref().and_then(|item| item.season_times(&now.today, &table));
        fast_menu::follow(menu, i32::from(season.season.days), fast_times::number_on(season.season, &now.today), times, &now);
    }
    Ok(())
}

/// Admin: every season, with the days that still lack times.
pub async fn seasons(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<FastSeasonAdminDto>>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let covered = state.catalog.fast_time_coverage().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    Ok(Json(snapshot.fast_seasons.iter().filter_map(|season| fast_times::admin_row(&index, season, &covered)).collect()))
}

/// Admin: the real first day, as the first of Ramadan in the lunar calendar. Times are kept by date, so they follow by themselves.
pub async fn update_season(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<FastSeasonPatchDto>) -> Result<Json<FastSeasonAdminDto>, AppError> {
    actor.require(Role::Admin)?;
    let snapshot = state.catalog.snapshot().await?;
    let before = snapshot.fast_seasons.iter().find(|season| season.id == id).ok_or(AppError::NotFound("season"))?;
    let is_its_month = |month: &&hijri_month::Model| month.month == RAMADAN && month.year == before.hijri_year && month.country_code == before.country_code;
    let month = snapshot.hijri_months.iter().find(is_its_month).ok_or(AppError::NotFound("month"))?;
    move_month(&state, &actor, month.id, &input.first_day, input.status).await?;
    let fresh = state.catalog.snapshot().await?;
    let covered = state.catalog.fast_time_coverage().await?;
    let index = CatalogIndex::new(&fresh, Locale::En);
    let row = fresh.fast_seasons.iter().find(|season| season.id == id).and_then(|season| fast_times::admin_row(&index, season, &covered));
    row.map(Json).ok_or(AppError::NotFound("season"))
}

/// (new days, changed days) of a table beside what is saved.
async fn differences(state: &AppState, times: &[fast_time::Model]) -> Result<(u32, u32), AppError> {
    let days = || times.iter().map(|row| row.day.as_str());
    let (Some(first), Some(last)) = (days().min(), days().max()) else { return Ok((0, 0)) };
    let saved = state.catalog.all_fast_times(first, last).await?;
    let known: HashMap<(&str, &str), &fast_time::Model> = saved.iter().map(|row| ((row.district_code.as_str(), row.day.as_str()), row)).collect();
    let (mut added, mut changed) = (0, 0);
    for row in times {
        match known.get(&(row.district_code.as_str(), row.day.as_str())) {
            None => added += 1,
            Some(old) if *old != row => changed += 1,
            Some(_) => {}
        }
    }
    Ok((added, changed))
}

/// Admin: load an official table for the season that is on or comes next. One problem and nothing is saved.
pub async fn import_times(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Json(input): Json<FastTimesImportDto>) -> Result<Json<FastTimesImportResultDto>, AppError> {
    actor.require(Role::Admin)?;
    if input.data.len() > MOST_BYTES {
        return Err(AppError::field("data", "keep a file under 1 MB"));
    }
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let day = today();
    let Season { season, .. } = fast_times::current(&index, COUNTRY, &day).ok_or(AppError::NotFound("season"))?;
    let checked = fast_import::check(&input.data, &snapshot.districts, season).map_err(|message| AppError::field("data", &message))?;
    let (added, changed) = differences(&state, &checked.times).await?;
    let count = |number: usize| u32::try_from(number).unwrap_or(u32::MAX);
    let saved = !input.dry_run && checked.issues.is_empty();
    let mut result = FastTimesImportResultDto {
        rows: count(checked.times.len()),
        districts: count(checked.districts),
        days: count(checked.days),
        added,
        changed,
        problems: count(checked.issues.len()),
        rejected: checked.issues,
        saved,
    };
    result.rejected.truncate(MOST_ISSUES);
    if saved {
        state.catalog.save_fast_times(season.id, checked.times, &day).await?;
        let subject = format!("{} {}", season.country_code, season.hijri_year);
        state.accounts.audit(actor.user_id, "fasting.times_imported", &subject, json!({ "rows": result.rows, "added": added, "changed": changed })).await;
    }
    Ok(Json(result))
}
