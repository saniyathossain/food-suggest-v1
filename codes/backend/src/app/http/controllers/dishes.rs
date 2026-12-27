//! Dishes of an account: keeping them, and a dish as a meal. The tier is checked here, so a hidden button is never the only guard.
use crate::app::dtos::admin::SavedDto;
use crate::app::dtos::kitchen::{DishInputDto, KeptDishDto, KeptDishesDto};
use crate::app::dtos::meal::DishMealInputDto;
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{FeatureKey, Locale};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::me::require;
use crate::app::http::controllers::meals::{client_key, day_or_today, is_client_key};
use crate::app::http::middleware::Viewer;
use crate::app::models::user;
use crate::app::repositories::{DishFields, MealDishFields};
use crate::app::services::entitlements::Entitlements;
use crate::app::services::{billing, dishes, kitchen, CatalogIndex};
use crate::bootstrap::AppState;
use axum::extract::{Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::Json;
use serde_json::{json, Value};

/// How many dishes the account's tier keeps; None = no limit.
fn most(index: &CatalogIndex<'_>, viewer: &user::Model) -> Option<usize> {
    Entitlements::of(index, billing::effective_tier(viewer)).count(FeatureKey::Dishes)
}

pub async fn list(State(state): State<AppState>, Viewer(viewer): Viewer, Query(query): Query<LocaleQuery>) -> Result<Json<KeptDishesDto>, AppError> {
    let rows = state.dishes.of(viewer.id).await?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, query.locale(state.config.app.locale));
    Ok(Json(KeptDishesDto { dishes: rows.iter().map(|row| dishes::kept(&index, row)).collect(), most: most(&index, &viewer).and_then(|most| i32::try_from(most).ok()) }))
}

/// The same key again changes the dish: a phone may send it until an answer comes.
pub async fn keep(State(state): State<AppState>, Viewer(viewer): Viewer, Path(key): Path<String>, Query(query): Query<LocaleQuery>, Json(input): Json<DishInputDto>) -> Result<Json<KeptDishDto>, AppError> {
    if !is_client_key(&key) {
        return Err(AppError::field("key", "8 to 64 letters, digits or hyphens"));
    }
    let (name, method) = dishes::check(&input)?;
    let snapshot = state.catalog.snapshot().await?;
    let index = CatalogIndex::new(&snapshot, query.locale(state.config.app.locale));
    let most = most(&index, &viewer).map(|most| most as u64);
    let saved = state.dishes.keep(viewer.id, &key, most, DishFields { name, servings: input.servings, method, parts: json!(input.parts) }).await?;
    Ok(Json(dishes::kept(&index, &saved)))
}

pub async fn remove(State(state): State<AppState>, Viewer(viewer): Viewer, Path(key): Path<String>) -> Result<StatusCode, AppError> {
    state.dishes.delete(viewer.id, &key).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// What was eaten: which recipe, its name, the servings its parts make, the parts.
fn eaten_dish(index: &CatalogIndex<'_>, input: DishMealInputDto) -> Result<(Option<i32>, Value, i16, Value), AppError> {
    if let Some(slug) = input.recipe.as_deref() {
        let recipe = index.snapshot.recipes.iter().find(|item| item.published && item.slug == slug).ok_or_else(|| AppError::field("recipe", "unknown recipe"))?;
        let (ask, _) = dishes::of_recipe(index, recipe).ok_or_else(|| AppError::field("recipe", "this one cannot be counted"))?;
        return Ok((Some(recipe.id), recipe.title.clone(), ask.servings, json!(ask.parts)));
    }
    let name = input.name.unwrap_or_default().trim().to_owned();
    if !(1..=dishes::MOST_NAME).contains(&name.chars().count()) {
        return Err(AppError::field("name", "1 to 80 letters"));
    }
    let ask = input.dish.filter(|ask| !ask.parts.is_empty()).ok_or_else(|| AppError::field("dish", "a recipe, or what went in"))?;
    kitchen::check(&ask)?;
    Ok((None, dishes::own_name(&name), ask.servings, json!(ask.parts)))
}

pub async fn eat(State(state): State<AppState>, Viewer(viewer): Viewer, Path(id): Path<i32>, headers: HeaderMap, Json(input): Json<DishMealInputDto>) -> Result<(StatusCode, Json<SavedDto>), AppError> {
    require(&state, &viewer, FeatureKey::MealLog, "meal_log").await?;
    let client_key = client_key(&headers)?;
    if !dishes::EATEN.contains(&input.eaten) {
        return Err(AppError::field("eaten", "a quarter of a serving to ten"));
    }
    let eaten_on = day_or_today(input.eaten_on.as_deref(), "eaten_on")?;
    let (eaten, meal) = (input.eaten, input.meal);
    let snapshot = state.catalog.snapshot().await?;
    let (recipe_id, name, servings, parts) = eaten_dish(&CatalogIndex::new(&snapshot, Locale::En), input)?;
    let saved = state.meals.add_dish(viewer.id, id, MealDishFields { recipe_id, name, servings, parts, eaten, eaten_on, meal, client_key }).await?;
    Ok((StatusCode::CREATED, Json(SavedDto { id: saved })))
}

pub async fn forget(State(state): State<AppState>, Viewer(viewer): Viewer, Path((id, entry)): Path<(i32, i32)>) -> Result<StatusCode, AppError> {
    require(&state, &viewer, FeatureKey::MealLog, "meal_log").await?;
    state.meals.delete_dish(viewer.id, id, entry).await?;
    Ok(StatusCode::NO_CONTENT)
}
