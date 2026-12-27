//! "What shall I cook today?" A dish is put together from the admin's patterns and the catalogue's foods (aidlc-docs/recipe-ideas-2026-12-27): no
//! language model, nothing sent out, nothing of the question kept. Pure functions over the snapshot.
mod dish;
mod pick;
#[cfg(test)]
mod seed_test;
mod shapes;

use crate::app::dtos::content::RecipeFiguresDto;
use crate::app::dtos::idea::{IdeaAnswerDto, IdeaAskDto, IdeaDto, IdeaWhyDto, KitchenAdminDto, MoodDto, MoodRowDto, MoodsDto, PatternRowDto};
use crate::app::enums::{IdeaReason, RecipeKind};
use crate::app::exceptions::AppError;
use crate::app::models::food;
use crate::app::services::{content, dishes, kitchen, CatalogIndex};
use pick::{Choice, Wishes};
use serde_json::Value;
use shapes::{Pattern, PEOPLE};
use std::collections::BTreeMap;

const MOST_SERVINGS: i16 = 12;
/// Of any list in the question.
const MOST_NAMED: usize = 40;

fn check(ask: &IdeaAskDto) -> Result<i16, AppError> {
    let mut wrong = BTreeMap::new();
    if !(0..=MOST_SERVINGS).contains(&ask.servings) {
        wrong.insert("servings".to_owned(), format!("1 to {MOST_SERVINGS}"));
    }
    if ask.minutes.is_some_and(|minutes| minutes < 1) {
        wrong.insert("minutes".to_owned(), "at least 1".to_owned());
    }
    let lists = [("conditions", ask.conditions.len()), ("allergens", ask.allergens.len()), ("without", ask.without.len()), ("have", ask.have.len()), ("seen", ask.seen.len())];
    wrong.extend(lists.into_iter().filter(|(_, length)| *length > MOST_NAMED).map(|(name, _)| (name.to_owned(), format!("at most {MOST_NAMED}"))));
    if !wrong.is_empty() {
        return Err(AppError::Validation(wrong));
    }
    Ok(if ask.servings == 0 { PEOPLE } else { ask.servings })
}

fn patterns<'a>(index: &CatalogIndex<'a>) -> Vec<Pattern<'a>> {
    index.snapshot.dish_patterns.iter().filter(|model| model.active).filter_map(Pattern::read).collect()
}

pub fn moods(index: &CatalogIndex<'_>) -> MoodsDto {
    let patterns = patterns(index);
    let has_dish = |slug: &str| patterns.iter().any(|pattern| pattern.moods.contains_key(slug));
    let moods = index.snapshot.moods.iter().filter(|mood| mood.active && has_dish(&mood.slug));
    MoodsDto {
        moods: moods.map(|mood| MoodDto { slug: mood.slug.clone(), name: index.text(&mood.name), lead: index.text(&mood.lead), icon: mood.icon.clone() }).collect(),
        kinds: RecipeKind::ALL.into_iter().filter(|kind| patterns.iter().any(|pattern| pattern.model.kind == *kind)).collect(),
    }
}

fn names_of(index: &CatalogIndex<'_>, chosen: &[Choice<'_>], is_so: impl Fn(&food::Model) -> bool) -> Vec<String> {
    chosen.iter().filter(|choice| is_so(choice.food)).map(|choice| index.text(&choice.kitchen.name)).collect()
}

/// Only what is true of this dish; the mood and the time are seen without words.
fn why(index: &CatalogIndex<'_>, chosen: &[Choice<'_>], wishes: &Wishes<'_>) -> Vec<IdeaWhyDto> {
    let reasons = [
        (IdeaReason::AtHome, names_of(index, chosen, |item| wishes.is_at_home(item))),
        (IdeaReason::Season, names_of(index, chosen, |item| wishes.is_in_season(item) == Some(true))),
        (IdeaReason::Advised, names_of(index, chosen, |item| wishes.is_advised(item))),
    ];
    reasons.into_iter().filter(|(_, foods)| !foods.is_empty()).map(|(reason, foods)| IdeaWhyDto { reason, foods }).collect()
}

/// `seed` decides when the question names none; `month` (1 to 12) is the reader's.
pub fn idea(index: &CatalogIndex<'_>, ask: &IdeaAskDto, seed: u32, month: u8) -> Result<IdeaAnswerDto, AppError> {
    let people = check(ask)?;
    let seed = ask.seed.unwrap_or(seed);
    let wishes = Wishes::new(index, ask, month);
    let Some((pattern, chosen)) = wishes.pick(patterns(index), seed) else { return Ok(IdeaAnswerDto { idea: None }) };
    let dish = dish::ask_of(&pattern, &chosen, &wishes, people);
    let figures = kitchen::figures(index, &dish)?;
    let mut recipe = content::detail(index, &dish::recipe_of(&pattern, &chosen, &wishes), people);
    // the dish has no row of its own to look its foods up by
    recipe.card.fit = figures.fit.clone();
    recipe.card.kcal = figures.each.kcal.map(dishes::whole);
    recipe.figures = Some(RecipeFiguresDto { each: figures.each.clone(), grams: figures.grams / i32::from(people), uncounted: Vec::new() });
    // timers and the step somebody stands at are kept by it
    recipe.card.slug = format!("idea-{seed}");
    let without_advice = names_of(index, &chosen, |item| wishes.has_no_advice(item));
    Ok(IdeaAnswerDto { idea: Some(IdeaDto { seed, pattern: pattern.model.slug.clone(), recipe, why: why(index, &chosen, &wishes), figures, ask: dish, without_advice }) })
}

/// "{fish} curry with {vegetable}" as "fish curry with vegetable".
fn plain_title(index: &CatalogIndex<'_>, title: &Value) -> String {
    index.text(title).replace(['{', '}'], "")
}

pub fn admin(index: &CatalogIndex<'_>) -> KitchenAdminDto {
    let snapshot = index.snapshot;
    let open = patterns(index);
    let count = |number: usize| i32::try_from(number).unwrap_or(i32::MAX);
    let dishes = |pattern: Option<Pattern<'_>>| pattern.map_or(0, |pattern| pattern.slots.iter().map(|slot| slot.foods.len()).product());
    KitchenAdminDto {
        moods: snapshot.moods.iter().map(|mood| MoodRowDto { id: mood.id, name: index.text(&mood.name), active: mood.active, patterns: count(open.iter().filter(|pattern| pattern.moods.contains_key(&mood.slug)).count()) }).collect(),
        patterns: snapshot
            .dish_patterns
            .iter()
            .map(|model| PatternRowDto { id: model.id, title: plain_title(index, &model.title), kind: model.kind, minutes: model.prep_minutes + model.cook_minutes, active: model.active, dishes: count(dishes(Pattern::read(model))) })
            .collect(),
    }
}
