//! The admin's side of a mode's menus: every dish as it is stored, and the parts of a meal that could leave somebody with nothing.
use crate::app::dtos::fast_menu::{DishBriefDto, MenuAdminDto, MenuDishAdminDto, MenuDishInputDto, MenuGapDto, MenuSlotDto};
use crate::app::enums::{Allergen, DishKind};
use crate::app::exceptions::AppError;
use crate::app::models::{diet_mode, diet_mode_dish};
use crate::app::services::fast_menu::{dish, parts, slots, Verdicts};
use crate::app::services::CatalogIndex;
use std::collections::BTreeSet;

/// Parts where a person with every condition and every allergy finds no dish. When there are none, nobody can: fewer conditions
/// only ever allow more.
pub fn gaps(index: &CatalogIndex<'_>, mode: &diet_mode::Model) -> Vec<MenuGapDto> {
    let conditions: Vec<i32> = index.snapshot.conditions.iter().filter(|item| item.active).map(|item| item.id).collect();
    let allergens: Vec<Allergen> = index.snapshot.food_allergens.iter().map(|row| row.allergen).collect();
    let everything = Verdicts::of(index, &conditions, &allergens);
    let mut found = Vec::new();
    for slot in slots(index, mode) {
        for part in parts(index, slot.id).iter().filter(|part| !part.dishes.iter().any(|dish| dish.suits(&everything))) {
            let barred = part.dishes.iter().map(|dish| dish.barred(index, &everything)).collect();
            found.push(MenuGapDto { slot: slot.slug.clone(), set: part.set_no, part: part.part, barred });
        }
    }
    found
}

/// The stored name of a dish, also when nobody sees it at the moment.
fn stored(index: &CatalogIndex<'_>, row: &diet_mode_dish::Model) -> Option<DishBriefDto> {
    if let Some(food) = index.snapshot.foods.iter().find(|item| Some(item.id) == row.food_id) {
        return Some(DishBriefDto { kind: DishKind::Food, slug: food.slug.clone(), name: index.text(&food.name) });
    }
    let recipe = index.snapshot.recipes.iter().find(|item| Some(item.id) == row.recipe_id)?;
    Some(DishBriefDto { kind: DishKind::Recipe, slug: recipe.slug.clone(), name: index.text(&recipe.title) })
}

pub fn view(index: &CatalogIndex<'_>, mode: &diet_mode::Model) -> MenuAdminDto {
    let slots = slots(index, mode);
    let rows = || index.snapshot.mode_dishes.iter().filter_map(|row| slots.iter().find(|slot| slot.id == row.slot_id).map(|slot| (slot, row)));
    let dishes = rows().filter_map(|(slot, row)| {
        Some(MenuDishAdminDto { id: row.id, brief: stored(index, row)?, slot: slot.slug.clone(), set: row.set_no, part: row.part, live: dish(index, row.food_id, row.recipe_id).is_some() })
    });
    MenuAdminDto {
        dishes: dishes.collect(),
        sets: rows().map(|(_, row)| row.set_no).collect::<BTreeSet<_>>().into_iter().collect(),
        slots: slots.iter().map(|slot| MenuSlotDto { slug: slot.slug.clone(), name: index.text(&slot.name) }).collect(),
        gaps: gaps(index, mode),
    }
}

/// The row a new dish becomes, at the end of its part.
pub fn new_row(index: &CatalogIndex<'_>, mode: &diet_mode::Model, input: &MenuDishInputDto) -> Result<diet_mode_dish::Model, AppError> {
    let slot = slots(index, mode).into_iter().find(|slot| slot.slug == input.slot).ok_or_else(|| AppError::field("slot", "this way of eating has no such meal"))?;
    let own = || index.snapshot.mode_dishes.iter().filter(|row| row.slot_id == slot.id);
    if !own().any(|row| row.set_no == input.set) {
        return Err(AppError::field("set", "no such menu"));
    }
    let (food_id, recipe_id) = match input.kind {
        DishKind::Food => (index.food_by_slug(&input.slug).map(|food| food.id), None),
        DishKind::Recipe => (None, index.snapshot.recipes.iter().find(|item| item.published && item.slug == input.slug).map(|item| item.id)),
    };
    if food_id.is_none() && recipe_id.is_none() {
        return Err(AppError::field("slug", "unknown dish"));
    }
    let same_part: Vec<_> = own().filter(|row| row.set_no == input.set && row.part == input.part).collect();
    if same_part.iter().any(|row| row.food_id == food_id && row.recipe_id == recipe_id) {
        return Err(AppError::field("slug", "already in this part of the meal"));
    }
    let sort = same_part.iter().map(|row| row.sort + 1).max().unwrap_or(0);
    Ok(diet_mode_dish::Model { id: 0, slot_id: slot.id, set_no: input.set, part: input.part, food_id, recipe_id, sort })
}

/// The dishes of a part with one of them moved to a new place, numbered again from 0.
pub fn moved(rows: &[diet_mode_dish::Model], id: i32, place: usize) -> Result<Vec<diet_mode_dish::Model>, AppError> {
    let row = rows.iter().find(|row| row.id == id).ok_or(AppError::NotFound("dish"))?;
    let mut part: Vec<_> = rows.iter().filter(|other| other.id != id && (other.slot_id, other.set_no, other.part) == (row.slot_id, row.set_no, row.part)).cloned().collect();
    part.insert(place.min(part.len()), row.clone());
    for (sort, item) in (0_i16..).zip(part.iter_mut()) {
        item.sort = sort;
    }
    Ok(part)
}
