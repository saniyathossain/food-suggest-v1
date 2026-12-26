//! Admin: the methods times are worked out by, and which of them, and whose moon, a country goes by.
use crate::app::dtos::fasting_year::{CountryTimesDto, CountryTimesInputDto, TimeMethodAdminDto, TimeMethodInputDto};
use crate::app::enums::Role;
use crate::app::exceptions::AppError;
use crate::app::http::middleware::AdminActor;
use crate::app::models::time_method;
use crate::app::support::i18n::LocalizedText;
use crate::bootstrap::AppState;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::{Extension, Json};
use serde_json::json;

/// as the table itself demands
const ANGLES: std::ops::RangeInclusive<f64> = 10.0..=20.0;
const CARE: std::ops::RangeInclusive<i16> = 0..=15;

pub async fn methods(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<TimeMethodAdminDto>>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let used = |slug: &str| snapshot.countries.iter().filter(|country| country.time_method.as_deref() == Some(slug)).count();
    let row = |item: &time_method::Model| TimeMethodAdminDto {
        slug: item.slug.clone(),
        fields: TimeMethodInputDto { name: LocalizedText::from_json(&item.name), fajr_angle: item.fajr_angle, sehri_care: item.sehri_care, fajr_care: item.fajr_care, iftar_care: item.iftar_care },
        only_in: item.only_in.clone(),
        countries: u32::try_from(used(&item.slug)).unwrap_or(u32::MAX),
    };
    Ok(Json(snapshot.time_methods.iter().map(row).collect()))
}

pub async fn save_method(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(slug): Path<String>, Json(input): Json<TimeMethodInputDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Admin)?;
    if !ANGLES.contains(&input.fajr_angle) {
        return Err(AppError::field("fajr_angle", "10 to 20 degrees"));
    }
    if ![input.sehri_care, input.fajr_care, input.iftar_care].iter().all(|minutes| CARE.contains(minutes)) {
        return Err(AppError::field("sehri_care", "0 to 15 minutes"));
    }
    if input.name.en.trim().is_empty() || input.name.bn.trim().is_empty() {
        return Err(AppError::field("name", "the name in both languages"));
    }
    let snapshot = state.catalog.snapshot().await?;
    let before = snapshot.time_methods.iter().find(|item| item.slug == slug).ok_or(AppError::NotFound("method"))?;
    let after = time_method::Model { name: input.name.to_json(), fajr_angle: input.fajr_angle, sehri_care: input.sehri_care, fajr_care: input.fajr_care, iftar_care: input.iftar_care, ..before.clone() };
    state.catalog.save_time_method(after).await?;
    let numbers = |angle: f64, care: [i16; 3]| json!({ "fajr_angle": angle, "care": care });
    let detail = json!({ "from": numbers(before.fajr_angle, [before.sehri_care, before.fajr_care, before.iftar_care]), "to": numbers(input.fajr_angle, [input.sehri_care, input.fajr_care, input.iftar_care]) });
    state.accounts.audit(actor.user_id, "fasting.method_saved", &slug, detail).await;
    Ok(StatusCode::NO_CONTENT)
}

pub async fn countries(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<CountryTimesDto>>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let rows = snapshot.countries.iter().map(|item| CountryTimesDto {
        code: item.code.clone(),
        name: LocalizedText::from_json(&item.name),
        fields: CountryTimesInputDto { method: item.time_method.clone(), moon: item.moon.clone() },
    });
    Ok(Json(rows.collect()))
}

pub async fn save_country(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(code): Path<String>, Json(input): Json<CountryTimesInputDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Admin)?;
    let snapshot = state.catalog.snapshot().await?;
    let before = snapshot.countries.iter().find(|item| item.code == code).ok_or(AppError::NotFound("country"))?;
    let method = input.method.filter(|slug| !slug.is_empty()).ok_or_else(|| AppError::field("method", "choose a method"))?;
    let is_offered = |item: &time_method::Model| item.slug == method && item.only_in.as_ref().is_none_or(|only| *only == code);
    if !snapshot.time_methods.iter().any(is_offered) {
        return Err(AppError::field("method", "not a method for this country"));
    }
    if !snapshot.hijri_months.iter().any(|month| month.country_code == input.moon) {
        return Err(AppError::field("moon", "no lunar months are known for it"));
    }
    state.catalog.save_country_times(before.id, &method, &input.moon).await?;
    let detail = json!({ "from": { "method": before.time_method, "moon": before.moon }, "to": { "method": method, "moon": input.moon } });
    state.accounts.audit(actor.user_id, "fasting.country_saved", &code, detail).await;
    Ok(StatusCode::NO_CONTENT)
}
