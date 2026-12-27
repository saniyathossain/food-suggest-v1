use crate::app::dtos::idea::{IdeaAnswerDto, IdeaAskDto, KitchenAdminDto, MoodsDto, SwitchDto};
use crate::app::dtos::kitchen::{DishAskDto, DishFiguresDto, MeasurePatchDto, MeasureRowDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::Role;
use crate::app::exceptions::AppError;
use crate::app::http::controllers::catalog::{cached, Cached};
use crate::app::http::middleware::AdminActor;
use crate::app::repositories::MeasureFields;
use crate::app::services::{ideas, kitchen, CatalogIndex};
use crate::app::support::clock::today;
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::StatusCode;
use axum::{Extension, Json};
use serde_json::json;

/// What the dish somebody is putting together comes to.
pub async fn figures(State(state): State<AppState>, Query(query): Query<LocaleQuery>, Json(ask): Json<DishAskDto>) -> Result<Json<DishFiguresDto>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(kitchen::figures(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)), &ask)?))
}

pub async fn moods(State(state): State<AppState>, Query(query): Query<LocaleQuery>) -> Result<Cached<MoodsDto>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    Ok(cached(ideas::moods(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)))))
}

/// A dish for how somebody feels. Nothing of the question is kept or logged.
pub async fn idea(State(state): State<AppState>, Query(query): Query<LocaleQuery>, Json(ask): Json<IdeaAskDto>) -> Result<Json<IdeaAnswerDto>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let month = today().get(5..7).and_then(|month| month.parse().ok()).unwrap_or(1);
    Ok(Json(ideas::idea(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)), &ask, rand::random(), month)?))
}

pub async fn admin_list(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Query(query): Query<LocaleQuery>) -> Result<Json<KitchenAdminDto>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(ideas::admin(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)))))
}

pub async fn switch_mood(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<SwitchDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    state.catalog.switch_mood(id, input.active).await?;
    state.accounts.audit(actor.user_id, "kitchen.mood_switched", &id.to_string(), json!({ "active": input.active })).await;
    Ok(StatusCode::NO_CONTENT)
}

pub async fn switch_pattern(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<SwitchDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    state.catalog.switch_pattern(id, input.active).await?;
    state.accounts.audit(actor.user_id, "kitchen.pattern_switched", &id.to_string(), json!({ "active": input.active })).await;
    Ok(StatusCode::NO_CONTENT)
}

/// What a spoon, a cup or a piece weighs: the list somebody who knows goes through.
pub async fn measures(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Query(query): Query<LocaleQuery>) -> Result<Json<Vec<MeasureRowDto>>, AppError> {
    // a medical reviewer reads it too
    actor.require(Role::MedicalReviewer)?;
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(kitchen::measures(&CatalogIndex::new(&snapshot, query.locale(state.config.app.locale)))))
}

/// Only a reviewer or an admin marks one checked, and from then on it is shown.
pub async fn save_measure(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<MeasurePatchDto>) -> Result<StatusCode, AppError> {
    actor.require_reviewer()?;
    if input.grams.is_some_and(|grams| !(1..=2000).contains(&grams)) {
        return Err(AppError::field("grams", "1 to 2000"));
    }
    state.catalog.save_measure(id, MeasureFields { grams: input.grams, checked: input.checked, by: actor.user_id }).await?;
    state.accounts.audit(actor.user_id, "kitchen.measure_saved", &id.to_string(), json!({ "grams": input.grams, "checked": input.checked })).await;
    Ok(StatusCode::NO_CONTENT)
}
