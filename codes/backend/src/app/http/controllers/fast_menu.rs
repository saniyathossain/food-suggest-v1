//! Admin: the menus of a mode's own meals. A gap (a part that could leave somebody with nothing) is shown at once after every change.
use crate::app::dtos::fast_menu::{MenuAdminDto, MenuDishInputDto, MenuDishMoveDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{Locale, Role};
use crate::app::exceptions::AppError;
use crate::app::http::middleware::AdminActor;
use crate::app::models::diet_mode;
use crate::app::services::{fast_menu_admin, CatalogIndex};
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::StatusCode;
use axum::{Extension, Json};
use serde_json::json;

/// The mode by its slug, also while it is switched off.
fn find<'snapshot>(index: &CatalogIndex<'snapshot>, slug: &str) -> Result<&'snapshot diet_mode::Model, AppError> {
    index.snapshot.modes.iter().find(|mode| mode.slug == slug).ok_or(AppError::NotFound("mode"))
}

pub async fn show(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(slug): Path<String>, Query(query): Query<LocaleQuery>) -> Result<Json<MenuAdminDto>, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, query.locale(state.config.app.locale));
    Ok(Json(fast_menu_admin::view(&index, find(&index, &slug)?)))
}

pub async fn add(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(slug): Path<String>, Json(input): Json<MenuDishInputDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let row = fast_menu_admin::new_row(&index, find(&index, &slug)?, &input)?;
    state.catalog.add_menu_dish(row).await?;
    state.accounts.audit(actor.user_id, "menu.dish_added", &input.slug, json!({ "mode": slug, "slot": input.slot, "set": input.set, "part": input.part })).await;
    Ok(StatusCode::CREATED)
}

pub async fn reorder(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>, Json(input): Json<MenuDishMoveDto>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let rows = fast_menu_admin::moved(&state.catalog.snapshot().await?.mode_dishes, id, usize::from(input.place))?;
    state.catalog.save_menu_dishes(rows).await?;
    state.accounts.audit(actor.user_id, "menu.dish_moved", &id.to_string(), json!({ "place": input.place })).await;
    Ok(StatusCode::NO_CONTENT)
}

pub async fn remove(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path(id): Path<i32>) -> Result<StatusCode, AppError> {
    actor.require(Role::Editor)?;
    let snapshot = state.catalog.snapshot().await?;
    let row = snapshot.mode_dishes.iter().find(|row| row.id == id).ok_or(AppError::NotFound("dish"))?;
    state.catalog.delete_menu_dish(id).await?;
    state.accounts.audit(actor.user_id, "menu.dish_removed", &id.to_string(), json!({ "slot": row.slot_id, "set": row.set_no, "part": row.part, "food": row.food_id, "recipe": row.recipe_id })).await;
    Ok(StatusCode::NO_CONTENT)
}
