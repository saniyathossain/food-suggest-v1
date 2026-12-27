//! What a dish comes to: every ingredient scaled to its weight, their sum, one serving of it and how it sits with each condition.
//! Pure functions over the catalog snapshot: no I/O, and nothing of the dish is kept.
use crate::app::dtos::catalog::NutrientsDto;
use crate::app::dtos::kitchen::{DishAskDto, DishFiguresDto, DishFormDto, DishPartAskDto, DishPartDto, DishSpoonDto};
use crate::app::enums::Spoon;
use crate::app::exceptions::AppError;
use crate::app::models::{food, food_variant};
use crate::app::services::{content, meals, CatalogIndex};
use std::collections::BTreeMap;
use std::ops::RangeInclusive;

pub const MOST_PARTS: usize = 40;
const SERVINGS: RangeInclusive<i16> = 1..=30;
const GRAMS: RangeInclusive<i16> = 1..=5000;

/// Oil and ghee: in 100 g at least so much of it is fat, and a spoon of one weighs as much as of another.
const ALL_FAT_G: f32 = 90.0;
const OIL_SPOONS: [(Spoon, i16); 2] = [(Spoon::Tea, 5), (Spoon::Table, 14)];

fn check(ask: &DishAskDto) -> Result<(), AppError> {
    let mut wrong = BTreeMap::new();
    if !SERVINGS.contains(&ask.servings) {
        wrong.insert("servings".to_owned(), format!("{} to {}", SERVINGS.start(), SERVINGS.end()));
    }
    if ask.parts.len() > MOST_PARTS {
        wrong.insert("parts".to_owned(), format!("at most {MOST_PARTS}"));
    }
    if ask.parts.iter().any(|part| !GRAMS.contains(&part.grams)) {
        wrong.insert("grams".to_owned(), format!("{} to {}", GRAMS.start(), GRAMS.end()));
    }
    if wrong.is_empty() { Ok(()) } else { Err(AppError::Validation(wrong)) }
}

/// An ingredient found in the catalogue, with what its weight brings.
struct Weighed<'a> {
    food: &'a food::Model,
    forms: Vec<&'a food_variant::Model>,
    form: Option<&'a food_variant::Model>,
    grams: i16,
    is_all_fat: bool,
    brings: NutrientsDto,
}

fn weigh<'a>(index: &CatalogIndex<'a>, part: &DishPartAskDto) -> Option<Weighed<'a>> {
    let food = index.food_by_slug(&part.food)?;
    let forms: Vec<&food_variant::Model> = index.snapshot.variants.iter().filter(|item| item.food_id == food.id).collect();
    let asked = part.form.as_deref().and_then(|slug| forms.iter().find(|item| item.slug == slug)).map(|item| item.id);
    let form = meals::variant_of(&forms, asked);
    let per_100g = form.and_then(|item| serde_json::from_value::<NutrientsDto>(item.per_100g.clone()).ok()).unwrap_or_default();
    let is_all_fat = per_100g.fat_g.is_some_and(|fat| fat >= ALL_FAT_G);
    Some(Weighed { food, form, forms, grams: part.grams, is_all_fat, brings: meals::portion(&per_100g, part.grams) })
}

fn spoons_of(is_all_fat: bool) -> Vec<DishSpoonDto> {
    if is_all_fat { OIL_SPOONS.map(|(spoon, grams)| DishSpoonDto { spoon, grams }).to_vec() } else { Vec::new() }
}

fn part_of(index: &CatalogIndex<'_>, item: &Weighed<'_>, energy: f32) -> DishPartDto {
    let kcal = item.brings.kcal;
    DishPartDto {
        food: item.food.slug.clone(),
        name: index.text(&item.food.name),
        image: index.food_cutout(item.food).or_else(|| index.food_image(item.food)),
        category: index.category_slug(item.food.category_id),
        form: item.form.map(|form| form.slug.clone()),
        forms: item.forms.iter().map(|form| DishFormDto { slug: form.slug.clone(), name: index.text(&form.name) }).collect(),
        grams: item.grams,
        spoons: spoons_of(item.is_all_fat),
        kcal,
        share: if energy > 0.0 { kcal.unwrap_or(0.0) / energy } else { 0.0 },
    }
}

pub fn figures(index: &CatalogIndex<'_>, ask: &DishAskDto) -> Result<DishFiguresDto, AppError> {
    check(ask)?;
    let weighed: Vec<Weighed<'_>> = ask.parts.iter().filter_map(|part| weigh(index, part)).collect();
    let total = meals::sum(&weighed.iter().map(|item| &item.brings).collect::<Vec<_>>());
    let each = meals::shared(&total, f32::from(ask.servings));
    let energy = total.kcal.unwrap_or(0.0);
    Ok(DishFiguresDto {
        servings: ask.servings,
        grams: weighed.iter().map(|item| i32::from(item.grams)).sum(),
        meters: meals::meters(&each),
        parts: weighed.iter().map(|item| part_of(index, item, energy)).collect(),
        fit: content::fit_of(index, &weighed.iter().map(|item| item.food.id).collect::<Vec<_>>()),
        uncounted: weighed.iter().filter(|item| item.brings.kcal.is_none()).map(|item| index.text(&item.food.name)).collect(),
        gone: ask.parts.iter().filter(|part| index.food_by_slug(&part.food).is_none()).map(|part| part.food.clone()).collect(),
        note: meals::note(index),
        total,
        each,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ask(servings: i16, grams: &[i16]) -> DishAskDto {
        DishAskDto { servings, parts: grams.iter().map(|&grams| DishPartAskDto { food: "potato".to_owned(), form: None, grams }).collect() }
    }

    #[test]
    fn a_dish_has_to_be_possible() {
        assert!(check(&ask(4, &[100, 5000])).is_ok());
        assert!(check(&ask(0, &[100])).is_err());
        assert!(check(&ask(31, &[100])).is_err());
        assert!(check(&ask(2, &[0])).is_err());
        assert!(check(&ask(2, &[-5])).is_err());
        assert!(check(&ask(2, &[5001])).is_err());
        assert!(check(&ask(2, &vec![10; MOST_PARTS + 1])).is_err());
    }

    #[test]
    fn only_fat_is_weighed_by_the_spoon() {
        assert_eq!(spoons_of(true).iter().map(|item| item.grams).collect::<Vec<_>>(), [5, 14]);
        assert!(spoons_of(false).is_empty());
    }

    #[test]
    fn a_serving_is_its_share_of_the_dish() {
        let potato = NutrientsDto { kcal: Some(87.0), protein_g: Some(1.9), ..NutrientsDto::default() };
        let oil = NutrientsDto { kcal: Some(884.0), ..NutrientsDto::default() };
        let total = meals::sum(&[&meals::portion(&potato, 400), &meals::portion(&oil, 20)]);
        assert_eq!(total.kcal, Some(524.8));
        let each = meals::shared(&total, 4.0);
        assert_eq!(each.kcal, Some(131.2));
        assert_eq!(each.protein_g, Some(1.9));
    }
}
