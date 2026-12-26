//! The treat day: a person's choice of day, meal and favourite, one day moved, and the admin's list of favourites.
use crate::app::dtos::treat_day::{TreatAdminDto, TreatDayInputDto, TreatDishInputDto, TreatDishPatchDto, TreatMoveDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{FeatureKey, Locale, Role};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::me::brands_for;
use crate::app::http::controllers::places::chosen;
use crate::app::http::middleware::{AdminActor, Viewer};
use crate::app::repositories::TreatFields;
use crate::app::services::entitlements::Entitlements;
use crate::app::services::{billing, personal, treat_admin, treat_day, CatalogIndex};
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::StatusCode;
use axum::{Extension, Json};
use serde_json::json;

/// Saves the whole choice. Turning it on needs an adult, and a yes to "I have asked my doctor" where that is asked.
pub async fn choose(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Json(input): Json<TreatDayInputDto>) -> Result<StatusCode, AppError> {
    let person = state.profiles.one(viewer.id, id).await?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let mut asked = false;
    if input.weekday.is_some() {
        if !Entitlements::of(&index, billing::effective_tier(&viewer)).allows(FeatureKey::TreatDay) {
            return Err(AppError::field("weekday", "not in your plan"));
        }
        let brands = brands_for(&state, std::slice::from_ref(&person)).await?;
        asked = personal::check_treat_day(&index, &person, &brands, &input)?;
    }
    let picked = input.dish.as_deref().filter(|slug| !slug.is_empty());
    let food_id = picked.map(|slug| treat_day::favourite(&index, slug).ok_or_else(|| AppError::field("dish", "not one of the favourites"))).transpose()?;
    let fields = TreatFields { weekday: input.weekday, meal: input.meal, food_id, asked };
    state.profiles.save_treat_day(viewer.id, id, fields).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// Moves the next treat day; its own date puts it back.
pub async fn shift(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, Json(input): Json<TreatMoveDto>) -> Result<StatusCode, AppError> {
    let person = state.profiles.one(viewer.id, id).await?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let place = chosen(&state, person.profile.place.as_deref()).await?;
    let next = personal::next_treat_day(&index, &person, place.as_ref()).ok_or_else(|| AppError::field("day", "the treat day is off"))?;
    if !next.days.contains(&input.day) {
        return Err(AppError::field("day", "within three days of the usual day"));
    }
    let to = Some(input.day).filter(|day| *day != next.regular_day);
    state.profiles.move_treat_day(viewer.id, id, next.regular_day, to).await?;
    Ok(StatusCode::NO_CONTENT)
}

pub async fn list(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Query(query): Query<LocaleQuery>) -> Result<Json<TreatAdminDto>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(treat_admin::view(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)))))
}

pub async fn add(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Json(input): Json<TreatDishInputDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let row = treat_admin::new_row(&CatalogIndex::new(&snapshot, Locale::En), &input)?;
    state.catalog.add_treat_dish(row).await?;
    state.accounts.audit(actor.user_id, "treat.dish_added", &input.food, json!({ "judged_as": input.judged_as, "swap": input.swap })).await;
    Ok(StatusCode::CREATED)
}

pub async fn update(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<TreatDishPatchDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let mut rows = state.catalog.snapshot().await?.treat_dishes.clone();
    if let Some(place) = input.place {
        rows = treat_admin::moved(&rows, id, usize::from(place))?;
    }
    let row = rows.iter_mut().find(|row| row.id == id).ok_or(AppError::NotFound("dish"))?;
    row.active = input.active.unwrap_or(row.active);
    state.catalog.save_treat_dishes(rows).await?;
    state.accounts.audit(actor.user_id, "treat.dish_changed", &id.to_string(), json!({ "place": input.place, "active": input.active })).await;
    Ok(StatusCode::NO_CONTENT)
}

pub async fn remove(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let row = snapshot.treat_dishes.iter().find(|row| row.id == id).ok_or(AppError::NotFound("dish"))?;
    state.catalog.delete_treat_dish(id).await?;
    state.accounts.audit(actor.user_id, "treat.dish_removed", &id.to_string(), json!({ "food": row.food_id, "swap": row.swap_recipe_id })).await;
    Ok(StatusCode::NO_CONTENT)
}
