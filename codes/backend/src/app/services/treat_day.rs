//! The treat day: one meal a week for a favourite. Elsewhere a food without a rule counts as fine; here a favourite is offered only when
//! every condition of the person has a rule for it and none says avoid. The lighter dishes are judged like any other meal.
use crate::app::dtos::fast_menu::LeftOutDto;
use crate::app::dtos::treat_day::{TreatAskDto, TreatDayDto, TreatDayInputDto, TreatNextDto, TreatPlateDto, TreatRecipeDto, TreatUncheckedDto};
use crate::app::enums::{Allergen, TreatMeal, Verdict};
use crate::app::exceptions::AppError;
use crate::app::models::{food, food_rule, profile, treat_dish};
use crate::app::services::diet_mode::{matches, Facts};
use crate::app::services::fast_menu::{dish, Dish, Verdicts};
use crate::app::services::fast_times::Season;
use crate::app::services::personal::{age_of, allergens_of};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{add_days, weekday};
use std::collections::HashSet;

const ADULT: u8 = 18;
const FRIDAY: i16 = 5;
const MOST_LIGHTER: usize = 3;
/// a day moves at most this far, so that each weekday can be chosen once and two treat days never meet
const FARTHEST_MOVE: i64 = 3;
/// weeks to look ahead: more than a month of fasting
const WEEKS_AHEAD: i64 = 8;

/// What a person's conditions and allergies say about one favourite.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Judged {
    Suits(Verdict),
    Avoid { condition: Option<i32>, allergen: Option<Allergen> },
    /// these conditions have no rule for it
    Unchecked(Vec<i32>),
}

fn rules<'snapshot>(index: &CatalogIndex<'snapshot>, row: &treat_dish::Model) -> Vec<&'snapshot food_rule::Model> {
    index.snapshot.rules.iter().filter(|rule| rule.food_id == row.food_id || Some(rule.food_id) == row.judged_as).collect()
}

/// The conditions that have no rule for a favourite, nor for the food it is judged as.
pub fn missing(index: &CatalogIndex<'_>, row: &treat_dish::Model, condition_ids: &[i32]) -> Vec<i32> {
    let known: HashSet<i32> = rules(index, row).iter().map(|rule| rule.condition_id).collect();
    condition_ids.iter().copied().filter(|id| !known.contains(id)).collect()
}

pub fn judge(index: &CatalogIndex<'_>, row: &treat_dish::Model, condition_ids: &[i32], allergens: &[Allergen]) -> Judged {
    let own = allergens_of(&row.allergens);
    let holds = |allergen: &Allergen| own.contains(allergen) || index.snapshot.food_allergens.iter().any(|item| item.food_id == row.food_id && item.allergen == *allergen);
    if let Some(allergen) = allergens.iter().copied().find(holds) {
        return Judged::Avoid { condition: None, allergen: Some(allergen) };
    }
    let rules: Vec<_> = rules(index, row).into_iter().filter(|rule| condition_ids.contains(&rule.condition_id)).collect();
    if let Some(rule) = rules.iter().find(|rule| rule.verdict == Verdict::Avoid) {
        return Judged::Avoid { condition: Some(rule.condition_id), allergen: None };
    }
    let missing = missing(index, row, condition_ids);
    if !missing.is_empty() {
        return Judged::Unchecked(missing);
    }
    Judged::Suits(rules.iter().map(|rule| rule.verdict).max_by_key(|verdict| verdict.strictness()).unwrap_or(Verdict::Allowed))
}

/// The favourites that are on, those that fit the meal first.
fn offered<'snapshot>(index: &CatalogIndex<'snapshot>, meal: TreatMeal) -> Vec<(&'snapshot treat_dish::Model, &'snapshot food::Model)> {
    let wants_main = meal != TreatMeal::Evening;
    let mut rows: Vec<_> = index.snapshot.treat_dishes.iter().filter(|row| row.active).filter_map(|row| Some((row, index.food(row.food_id)?))).collect();
    rows.sort_by_key(|(row, _)| row.is_main != wants_main);
    rows
}

fn recipe_dto(index: &CatalogIndex<'_>, recipe: &Dish<'_>) -> TreatRecipeDto {
    let brief = recipe.brief(index);
    TreatRecipeDto { slug: brief.slug, name: brief.name, image: recipe.image(), minutes: recipe.minutes() }
}

/// The lighter dishes that suit this person, each once, in the order of the favourites they stand in for.
fn lighter<'snapshot>(index: &CatalogIndex<'snapshot>, rows: &[(&treat_dish::Model, &food::Model)], person: &Verdicts<'_>) -> Vec<(i32, Dish<'snapshot>)> {
    let mut seen = HashSet::new();
    let ids = rows.iter().map(|(row, _)| row.swap_recipe_id).filter(|id| seen.insert(*id));
    ids.filter_map(|id| Some((id, dish(index, None, Some(id))?))).filter(|(_, dish)| dish.suits(person)).collect()
}

/// Is there a lighter dish for somebody with these conditions and allergies? The admin's check.
pub fn has_lighter(index: &CatalogIndex<'_>, condition_ids: &[i32], allergens: &[Allergen]) -> bool {
    !lighter(index, &offered(index, TreatMeal::Lunch), &Verdicts::of(index, condition_ids, allergens)).is_empty()
}

struct Table {
    plates: Vec<TreatPlateDto>,
    lighter: Vec<TreatRecipeDto>,
    left_out: Vec<LeftOutDto>,
    unchecked: Vec<TreatUncheckedDto>,
}

fn table(index: &CatalogIndex<'_>, person: &profile::Model, facts: &Facts<'_>) -> Table {
    let allergens = allergens_of(&person.allergens);
    let verdicts = Verdicts::of(index, facts.condition_ids, &allergens);
    let mut rows = offered(index, person.treat_meal);
    // their pick leads
    rows.sort_by_key(|(row, _)| Some(row.food_id) != person.treat_food_id);
    let recipes = lighter(index, &rows, &verdicts);
    let name_of = |id: i32| index.condition(id).map(|item| index.text(&item.name));
    let mut found = Table { plates: Vec::new(), lighter: recipes.iter().take(MOST_LIGHTER).map(|(_, dish)| recipe_dto(index, dish)).collect(), left_out: Vec::new(), unchecked: Vec::new() };
    for (row, food) in rows {
        let name = index.text(&food.name);
        match judge(index, row, facts.condition_ids, &allergens) {
            Judged::Suits(verdict) => found.plates.push(TreatPlateDto {
                slug: food.slug.clone(),
                name,
                image: index.food_image(food),
                cutout: index.food_cutout(food),
                category: index.category_slug(food.category_id),
                verdict,
                beside: dish(index, None, row.beside_recipe_id).filter(|dish| dish.suits(&verdicts)).map(|dish| dish.brief(index)),
                lighter: recipes.iter().find(|(id, _)| *id == row.swap_recipe_id).or(recipes.first()).map(|(_, dish)| recipe_dto(index, dish)),
            }),
            Judged::Avoid { condition, allergen } => found.left_out.push(LeftOutDto { name, verdict: Verdict::Avoid, condition: condition.and_then(name_of), allergen }),
            Judged::Unchecked(ids) => found.unchecked.push(TreatUncheckedDto { name, conditions: ids.into_iter().filter_map(name_of).collect() }),
        }
    }
    found
}

/// The food behind a favourite that is on.
pub fn favourite(index: &CatalogIndex<'_>, slug: &str) -> Option<i32> {
    let food = index.food_by_slug(slug)?;
    index.snapshot.treat_dishes.iter().any(|row| row.active && row.food_id == food.id).then_some(food.id)
}

/// The next treat day from today on. A fast stands in its way: `rest` is its first and last day.
pub fn next(chosen: i16, moved: Option<(&str, &str)>, today: &str, rest: Option<(&str, &str)>) -> Option<TreatNextDto> {
    let since = i64::from((weekday(today)? - chosen).rem_euclid(7));
    let is_fast = |day: &str| rest.is_some_and(|(first, last)| (first..=last).contains(&day));
    for week in 0..=WEEKS_AHEAD {
        let regular = add_days(today, week * 7 - since)?;
        let day = moved.filter(|(from, _)| *from == regular).map_or(regular.clone(), |(_, to)| to.to_owned());
        if day.as_str() < today || is_fast(&day) {
            continue;
        }
        let around = (-FARTHEST_MOVE..=FARTHEST_MOVE).filter_map(|offset| add_days(&regular, offset));
        let days = around.filter(|item| item.as_str() >= today && !is_fast(item)).collect();
        return Some(TreatNextDto { is_today: day == today, day, regular_day: regular, days });
    }
    None
}

fn rest_of<'season>(season: Option<&'season Season<'_>>) -> Option<(&'season str, &'season str)> {
    season.map(|season| (season.season.first_day.as_str(), season.last_day.as_str()))
}

fn moved(person: &profile::Model) -> Option<(&str, &str)> {
    person.treat_moved_from.as_deref().zip(person.treat_moved_to.as_deref())
}

/// The next treat day of a person who has turned it on.
pub fn next_of(person: &profile::Model, season: Option<&Season<'_>>, today: &str) -> Option<TreatNextDto> {
    next(person.treat_weekday?, moved(person), today, rest_of(season))
}

pub fn ask_first(index: &CatalogIndex<'_>, facts: &Facts<'_>) -> Vec<TreatAskDto> {
    let rows = index.snapshot.treat_ask_first.iter().filter(|row| matches(index, row.basis, &row.key, facts));
    rows.map(|row| TreatAskDto { basis: row.basis, key: row.key.clone(), name: index.snapshot.generics.iter().find(|item| item.slug == row.key).map(|item| item.name.clone()) }).collect()
}

/// What stands in the way of turning it on. The answer: does a "yes" about the doctor count? Only where there was something to ask about, so
/// a reason that comes up later is asked about then.
pub fn check(index: &CatalogIndex<'_>, birth_year: Option<i16>, facts: &Facts<'_>, input: &TreatDayInputDto) -> Result<bool, AppError> {
    if input.weekday.is_some_and(|day| !(0..=6).contains(&day)) {
        return Err(AppError::field("weekday", "0 (Sunday) to 6 (Saturday)"));
    }
    if age_of(birth_year).is_none_or(|age| age < ADULT) {
        return Err(AppError::field("birth_year", "for adults: 18 or older"));
    }
    let has_reason = !ask_first(index, facts).is_empty();
    if has_reason && !input.asked {
        return Err(AppError::field("asked", "ask your doctor first"));
    }
    Ok(has_reason)
}

/// None for anybody known to be under 18.
pub fn view(index: &CatalogIndex<'_>, person: &profile::Model, facts: &Facts<'_>, season: Option<&Season<'_>>, today: &str) -> Option<TreatDayDto> {
    let age = age_of(person.birth_year);
    if age.is_some_and(|age| age < ADULT) {
        return None;
    }
    let ask_first = ask_first(index, facts);
    let on = person.treat_weekday.is_some() && age.is_some();
    let is_open = on && (person.treat_asked || ask_first.is_empty());
    let next = if is_open { next_of(person, season, today) } else { None };
    // without the fast it would have been earlier
    let is_resting = next.is_some() && next.as_ref().map(|item| &item.day) != person.treat_weekday.and_then(|day| self::next(day, moved(person), today, None)).as_ref().map(|item| &item.day);
    let table = if is_open { table(index, person, facts) } else { Table { plates: Vec::new(), lighter: Vec::new(), left_out: Vec::new(), unchecked: Vec::new() } };
    Some(TreatDayDto {
        on,
        weekday: person.treat_weekday.unwrap_or(FRIDAY),
        meal: person.treat_meal,
        dish: person.treat_food_id.and_then(|id| index.food(id)).map(|food| food.slug.clone()),
        needs_birth_year: age.is_none(),
        ask_first,
        asked: person.treat_asked,
        rests_until: season.filter(|_| is_resting).map(|season| season.last_day.clone()),
        next,
        plates: table.plates,
        lighter: table.lighter,
        left_out: table.left_out,
        unchecked: table.unchecked,
    })
}

/// Every food on offer, also those inside the lighter dishes, for the checks against their medicines.
pub fn food_slugs(index: &CatalogIndex<'_>, treat: &TreatDayDto) -> HashSet<String> {
    let recipes: HashSet<&str> = treat.lighter.iter().chain(treat.plates.iter().filter_map(|plate| plate.lighter.as_ref())).map(|recipe| recipe.slug.as_str()).chain(treat.plates.iter().filter_map(|plate| plate.beside.as_ref()).map(|beside| beside.slug.as_str())).collect();
    let ids: HashSet<i32> = index.snapshot.recipes.iter().filter(|item| recipes.contains(item.slug.as_str())).map(|item| item.id).collect();
    let inside = index.snapshot.recipe_foods.iter().filter(|row| ids.contains(&row.recipe_id)).filter_map(|row| index.food(row.food_id)).map(|food| food.slug.clone());
    treat.plates.iter().map(|plate| plate.slug.clone()).chain(inside).collect()
}
