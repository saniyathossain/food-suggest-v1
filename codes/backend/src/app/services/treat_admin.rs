//! The admin's side of the treat day: the favourites as they are stored, the pairs nobody has judged, and who would be left with nothing.
use crate::app::dtos::treat_day::{TreatAdminDto, TreatDishAdminDto, TreatDishInputDto};
use crate::app::enums::Allergen;
use crate::app::exceptions::AppError;
use crate::app::models::treat_dish;
use crate::app::services::personal::allergens_of;
use crate::app::services::treat_day::{has_lighter, missing};
use crate::app::services::CatalogIndex;
use sea_orm::Iterable;
use serde_json::json;

/// Two conditions together, or one allergy, for which no lighter dish is left.
pub fn gaps(index: &CatalogIndex<'_>) -> Vec<String> {
    let conditions: Vec<_> = index.snapshot.conditions.iter().filter(|item| item.active).collect();
    let mut found: Vec<String> = Allergen::iter().filter(|allergen| !has_lighter(index, &[], &[*allergen])).map(|allergen| json!(allergen).as_str().unwrap_or_default().to_owned()).collect();
    for (place, first) in conditions.iter().enumerate() {
        for second in &conditions[place..] {
            if !has_lighter(index, &[first.id, second.id], &[]) {
                found.push(format!("{} + {}", index.text(&first.name), index.text(&second.name)));
            }
        }
    }
    found
}

pub fn view(index: &CatalogIndex<'_>) -> TreatAdminDto {
    let snapshot = index.snapshot;
    let conditions: Vec<i32> = snapshot.conditions.iter().filter(|item| item.active).map(|item| item.id).collect();
    let food = |id: i32| snapshot.foods.iter().find(|item| item.id == id);
    let recipe = |id: i32| snapshot.recipes.iter().find(|item| item.id == id).map(|item| index.text(&item.title));
    let dishes: Vec<TreatDishAdminDto> = snapshot
        .treat_dishes
        .iter()
        .filter_map(|row| {
            let own = food(row.food_id)?;
            Some(TreatDishAdminDto {
                id: row.id,
                slug: own.slug.clone(),
                name: index.text(&own.name),
                judged_as: row.judged_as.and_then(food).map(|item| index.text(&item.name)),
                is_main: row.is_main,
                allergens: allergens_of(&row.allergens),
                beside: row.beside_recipe_id.and_then(recipe),
                swap: recipe(row.swap_recipe_id)?,
                active: row.active && own.active,
                missing: missing(index, row, &conditions).into_iter().filter_map(|id| index.condition(id)).map(|item| index.text(&item.name)).collect(),
            })
        })
        .collect();
    TreatAdminDto { pairs: dishes.len() * conditions.len(), missing: dishes.iter().map(|dish| dish.missing.len()).sum(), gaps: gaps(index), dishes }
}

/// The row a new favourite becomes, at the end of the list.
pub fn new_row(index: &CatalogIndex<'_>, input: &TreatDishInputDto) -> Result<treat_dish::Model, AppError> {
    let food = |field: &'static str, slug: &str| index.food_by_slug(slug).map(|item| item.id).ok_or_else(|| AppError::field(field, "unknown food"));
    let recipe = |field: &'static str, slug: &str| index.snapshot.recipes.iter().find(|item| item.published && item.slug == slug).map(|item| item.id).ok_or_else(|| AppError::field(field, "unknown recipe"));
    let filled = |text: &Option<String>| text.clone().filter(|slug| !slug.is_empty());
    let food_id = food("food", &input.food)?;
    let rows = &index.snapshot.treat_dishes;
    if rows.iter().any(|row| row.food_id == food_id) {
        return Err(AppError::field("food", "already in the list"));
    }
    Ok(treat_dish::Model {
        id: 0,
        food_id,
        judged_as: filled(&input.judged_as).map(|slug| food("judged_as", &slug)).transpose()?,
        is_main: input.is_main,
        allergens: json!(input.allergens),
        beside_recipe_id: filled(&input.beside).map(|slug| recipe("beside", &slug)).transpose()?,
        swap_recipe_id: recipe("swap", &input.swap)?,
        sort: rows.iter().map(|row| row.sort + 1).max().unwrap_or(0),
        active: true,
    })
}

/// The favourites with one of them moved, numbered again from 0.
pub fn moved(rows: &[treat_dish::Model], id: i32, place: usize) -> Result<Vec<treat_dish::Model>, AppError> {
    let row = rows.iter().find(|row| row.id == id).ok_or(AppError::NotFound("dish"))?;
    let mut list: Vec<_> = rows.iter().filter(|other| other.id != id).cloned().collect();
    list.insert(place.min(list.len()), row.clone());
    for (sort, item) in (0_i16..).zip(list.iter_mut()) {
        item.sort = sort;
    }
    Ok(list)
}
