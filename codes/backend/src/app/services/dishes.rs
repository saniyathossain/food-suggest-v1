//! Dishes that are kept or eaten: what an account's own dish comes to, what a serving of our recipes comes to, and what a dish in the meal log
//! brought that day. Pure functions over the catalog snapshot: no I/O.
use crate::app::dtos::catalog::NutrientsDto;
use crate::app::dtos::content::RecipeFiguresDto;
use crate::app::dtos::kitchen::{DishAskDto, DishInputDto, DishPartAskDto, KeptDishDto, KeptPartDto};
use crate::app::dtos::meal::DishMealDto;
use crate::app::dtos::share::ExportDishMealDto;
use crate::app::exceptions::AppError;
use crate::app::models::{dish, meal_dish, recipe};
use crate::app::services::catalog::media_url;
use crate::app::services::kitchen::{self, Weighed};
use crate::app::services::{meals, CatalogIndex};
use serde_json::{json, Value};
use std::ops::RangeInclusive;

pub const MOST_NAME: usize = 80;
pub const MOST_METHOD: usize = 2000;
/// Servings one person can have eaten.
pub const EATEN: RangeInclusive<f32> = 0.25..=10.0;

fn parts_of(parts: &Value) -> Vec<DishPartAskDto> {
    serde_json::from_value(parts.clone()).unwrap_or_default()
}

fn weigh_all<'a>(index: &CatalogIndex<'a>, parts: &[DishPartAskDto]) -> Vec<Weighed<'a>> {
    parts.iter().filter_map(|part| kitchen::weigh(index, part)).collect()
}

fn total_of(weighed: &[Weighed<'_>]) -> NutrientsDto {
    meals::sum(&weighed.iter().map(|item| &item.brings).collect::<Vec<_>>())
}

fn grams_of(weighed: &[Weighed<'_>]) -> f32 {
    weighed.iter().map(|item| f32::from(item.grams)).sum()
}

pub fn whole(value: f32) -> i32 {
    // a dish weighs at most 40 x 5000 g and energy is far below what an i32 holds
    #[allow(clippy::cast_possible_truncation)]
    let rounded = value.round() as i32;
    rounded
}

/// Checks a dish that is to be kept and trims its words.
pub fn check(input: &DishInputDto) -> Result<(String, String), AppError> {
    kitchen::check(&DishAskDto { servings: input.servings, parts: input.parts.clone() })?;
    let (name, method) = (input.name.trim(), input.method.trim());
    if name.chars().count() > MOST_NAME {
        return Err(AppError::field("name", "at most 80 letters"));
    }
    if method.chars().count() > MOST_METHOD {
        return Err(AppError::field("method", "at most 2000 letters"));
    }
    Ok((name.to_owned(), method.to_owned()))
}

pub fn kept(index: &CatalogIndex<'_>, row: &dish::Model) -> KeptDishDto {
    let parts = parts_of(&row.parts);
    let weighed = weigh_all(index, &parts);
    let has_figures = weighed.iter().any(|item| item.brings.kcal.is_some());
    let name = |slug: &str| index.food_by_slug(slug).map_or_else(|| slug.to_owned(), |food| index.text(&food.name));
    KeptDishDto {
        key: row.client_key.clone(),
        name: row.name.clone(),
        servings: row.servings,
        method: row.method.clone(),
        kcal: total_of(&weighed).kcal.filter(|_| has_figures).map(|kcal| whole(kcal / f32::from(row.servings.max(1)))),
        parts: parts.into_iter().map(|part| KeptPartDto { name: name(&part.food), food: part.food, form: part.form, grams: part.grams }).collect(),
    }
}

/// One of our recipes as a dish that can be counted, and the names of what is left out. None = its lines have no weights.
pub fn of_recipe(index: &CatalogIndex<'_>, recipe: &recipe::Model) -> Option<(DishAskDto, Vec<String>)> {
    let lines = recipe.ingredients.as_array()?;
    let parts: Vec<DishPartAskDto> = lines.iter().filter_map(|line| line.get("counts")).filter_map(|counts| serde_json::from_value(counts.clone()).ok()).collect();
    if parts.is_empty() {
        return None;
    }
    let uncounted = lines.iter().filter(|line| line.get("counts").is_none()).filter_map(|line| line.get("item")).map(|item| index.text(item)).collect();
    Some((DishAskDto { servings: recipe.servings.max(1), parts }, uncounted))
}

pub fn recipe_figures(index: &CatalogIndex<'_>, recipe: &recipe::Model) -> Option<RecipeFiguresDto> {
    let (ask, uncounted) = of_recipe(index, recipe)?;
    let weighed = weigh_all(index, &ask.parts);
    let servings = f32::from(ask.servings);
    Some(RecipeFiguresDto { each: meals::shared(&total_of(&weighed), servings), grams: whole(grams_of(&weighed) / servings), uncounted })
}

/// A dish of the meal log, worked out.
pub struct EatenDish<'a> {
    pub row: &'a meal_dish::Model,
    pub parts: Vec<Weighed<'a>>,
    /// how much of the pot was eaten (0.5 = half)
    pub part_of_pot: f32,
    pub nutrients: NutrientsDto,
}

pub fn eaten<'a>(index: &CatalogIndex<'a>, rows: &'a [meal_dish::Model]) -> Vec<EatenDish<'a>> {
    rows.iter()
        .map(|row| {
            let parts = weigh_all(index, &parts_of(&row.parts));
            let part_of_pot = row.eaten / f32::from(row.servings.max(1));
            let mut nutrients = meals::shared(&total_of(&parts), part_of_pot.recip());
            // nothing in it has a figure: that is not the same as no energy
            nutrients.kcal = nutrients.kcal.filter(|_| parts.iter().any(|part| part.brings.kcal.is_some()));
            EatenDish { row, part_of_pot, nutrients, parts }
        })
        .collect()
}

pub fn meal(index: &CatalogIndex<'_>, item: &EatenDish<'_>) -> DishMealDto {
    let recipe = item.row.recipe_id.and_then(|id| index.snapshot.recipes.iter().find(|recipe| recipe.id == id && recipe.published));
    DishMealDto {
        id: item.row.id,
        meal: item.row.meal,
        name: index.text(&item.row.name),
        recipe: recipe.map(|recipe| recipe.slug.clone()),
        image: recipe.and_then(|recipe| media_url(recipe.media_id)),
        eaten: item.row.eaten,
        grams: whole(grams_of(&item.parts) * item.part_of_pot),
        nutrients: item.nutrients.clone(),
    }
}

/// Every dish that was eaten with its person and day, for the data export.
pub fn export(index: &CatalogIndex<'_>, rows: &[meal_dish::Model]) -> Vec<ExportDishMealDto> {
    eaten(index, rows).iter().map(|item| ExportDishMealDto { profile_id: item.row.profile_id, eaten_on: item.row.eaten_on.clone(), dish: meal(index, item) }).collect()
}

/// Somebody's own dish has one name, whatever language is read later.
pub fn own_name(name: &str) -> Value {
    json!({ "en": name, "bn": name })
}
