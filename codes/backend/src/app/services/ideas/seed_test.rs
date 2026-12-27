//! Cooks from the real rows (database/seeders/dish_ideas.sql): every mood, many seeds, both languages.
use super::*;
use crate::app::dtos::idea::IdeaAskDto;
use crate::app::enums::{Allergen, FoodOrigin, Locale, Verdict};
use crate::app::models::{condition, dish_food, dish_pattern, food_allergen, food_rule, mood};
use crate::app::repositories::CatalogSnapshot;
use serde_json::{json, Value};
use std::collections::{BTreeSet, HashSet};

const ROWS: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/database/seeders/dish_ideas.sql"));
const JUNE: u8 = 6;

fn rows(tag: &str) -> Vec<Value> {
    let mark = format!("${tag}$");
    serde_json::from_str(ROWS.split(&mark).nth(1).expect(tag)).expect(tag)
}

fn model<Row: serde::de::DeserializeOwned>(at: usize, row: &Value, more: Value) -> Row {
    let mut whole = row.clone();
    whole["id"] = json!(at + 1);
    whole["active"] = json!(true);
    whole["sort"] = json!(at);
    whole.as_object_mut().expect("a row").extend(more.as_object().expect("fields").clone());
    serde_json::from_value(whole).expect("a row of the table")
}

/// The seeded rows over foods with made-up ids.
fn kitchen() -> CatalogSnapshot {
    let patterns: Vec<dish_pattern::Model> = rows("patterns").iter().enumerate().map(|(at, row)| model(at, row, json!({}))).collect();
    let named = rows("foods");
    let staples = patterns.iter().flat_map(|pattern| pattern.pantry.as_array().expect("a pantry").clone()).filter_map(|row| row.get("food").and_then(Value::as_str).map(str::to_owned));
    let slugs: BTreeSet<String> = named.iter().map(|row| row["food"].as_str().expect("a slug").to_owned()).chain(staples).collect();
    let foods: Vec<food::Model> = slugs
        .iter()
        .enumerate()
        .map(|(at, slug)| food::Model {
            id: i32::try_from(at).expect("few") + 1,
            slug: slug.clone(),
            category_id: 1,
            name: json!({ "en": slug, "bn": slug }),
            country_code: None,
            active: true,
            media_id: None,
            cutout_media_id: None,
            gi: None,
            gi_source_id: None,
            subcategory_id: None,
            origin: FoodOrigin::Local,
            season: (slug == "kakrol").then(|| json!([5, 6, 7])),
            cost_band: None,
            age_from_months: None,
        })
        .collect();
    let id_of = |slug: &str| foods.iter().find(|item| item.slug == slug).map(|item| item.id).expect("a food");
    let dish_foods: Vec<dish_food::Model> = named.iter().enumerate().map(|(at, row)| model(at, row, json!({ "food_id": id_of(row["food"].as_str().expect("a slug")) }))).collect();
    let moods: Vec<mood::Model> = rows("moods").iter().enumerate().map(|(at, row)| model(at, row, json!({}))).collect();
    CatalogSnapshot { food_allergens: vec![food_allergen::Model { food_id: id_of("doi"), allergen: Allergen::Milk }], foods, dish_foods, moods, dish_patterns: patterns, ..CatalogSnapshot::default() }
}

fn dish(snapshot: &CatalogSnapshot, ask: &IdeaAskDto, seed: u32, locale: Locale) -> Option<IdeaDto> {
    idea(&CatalogIndex::new(snapshot, locale), ask, seed, JUNE).expect("a good question").idea
}

fn ask(mood: &str) -> IdeaAskDto {
    IdeaAskDto { mood: Some(mood.to_owned()), servings: 3, ..IdeaAskDto::default() }
}

#[test]
fn every_pattern_reads_and_every_food_it_names_has_a_kitchen_name() {
    let snapshot = kitchen();
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let read = patterns(&index);
    assert_eq!(read.len(), snapshot.dish_patterns.len());
    let moods: HashSet<&str> = snapshot.moods.iter().map(|mood| mood.slug.as_str()).collect();
    for pattern in &read {
        assert!(pattern.moods.iter().all(|(mood, weight)| moods.contains(mood.as_str()) && (1..=5).contains(weight)), "{}", pattern.model.slug);
        for slug in pattern.slots.iter().flat_map(|slot| &slot.foods) {
            let id = index.food_by_slug(slug).expect("a food").id;
            assert!(snapshot.dish_foods.iter().any(|row| row.food_id == id), "{slug}");
        }
    }
}

#[test]
fn every_mood_gives_whole_dishes_in_both_languages() {
    let snapshot = kitchen();
    for mood in &snapshot.moods {
        for seed in 0..60 {
            let [en, bn] = [Locale::En, Locale::Bn].map(|locale| dish(&snapshot, &ask(&mood.slug), seed, locale).expect("a dish"));
            assert_eq!((en.pattern.as_str(), en.ask.parts.len()), (bn.pattern.as_str(), bn.ask.parts.len()));
            let once: HashSet<&str> = en.ask.parts.iter().map(|part| part.food.as_str()).collect();
            assert_eq!(once.len(), en.ask.parts.len(), "a food is weighed once in {}", en.pattern);
            assert_eq!(en.recipe.timers.len(), bn.recipe.timers.len());
            for found in [&en, &bn] {
                let recipe = &found.recipe;
                let said = [&recipe.card.title, &recipe.card.summary].into_iter().chain(&recipe.steps).chain(&recipe.tips);
                assert!(said.clone().all(|text| !text.is_empty() && !text.contains(['{', '}'])), "{}: {said:?}", found.pattern);
                assert!(recipe.steps.len() >= 3 && recipe.ingredients.iter().all(|line| !line.item.is_empty() && !line.amount.is_empty()));
                assert!(found.figures.gone.is_empty() && recipe.amounts_for == 3);
            }
            assert!(!bn.recipe.steps.iter().any(|step| step.chars().any(|letter| letter.is_ascii_alphabetic())), "{}: {:?}", bn.pattern, bn.recipe.steps);
        }
    }
}

#[test]
fn the_same_seed_is_the_same_dish_for_any_number_of_people() {
    let snapshot = kitchen();
    let one = dish(&snapshot, &ask("rainy"), 7, Locale::En).expect("a dish");
    let more = dish(&snapshot, &IdeaAskDto { servings: 6, seed: Some(7), ..ask("rainy") }, 99, Locale::En).expect("a dish");
    assert_eq!(one.recipe.card.title, more.recipe.card.title);
    assert_eq!(more.recipe.amounts_for, 6);
    let titles: HashSet<String> = (0..40).filter_map(|seed| dish(&snapshot, &ask("rainy"), seed, Locale::En)).map(|found| found.recipe.card.title).collect();
    assert!(titles.len() > 15, "{}", titles.len());
}

#[test]
fn what_may_not_go_in_never_does() {
    let mut snapshot = kitchen();
    let blank: condition::Model = serde_json::from_value(json!({ "id": 1, "slug": "gout", "name": {}, "summary": {}, "icon": "", "color": "", "media_id": null, "active": true, "sort": 1, "reviewed_by": null, "reviewed_on": null })).expect("a condition");
    snapshot.conditions.push(blank);
    let id_of = |slug: &str| snapshot.foods.iter().find(|item| item.slug == slug).map(|item| item.id).expect("a food");
    let rule = |at: i32, slug: &str, verdict: Verdict| food_rule::Model { id: at, condition_id: 1, food_id: id_of(slug), verdict, reason: json!({}), source_id: None, reviewed_by: None, reviewed_on: None };
    snapshot.rules = vec![rule(1, "chingri", Verdict::Avoid), rule(2, "lau", Verdict::Recommended)];
    let question = IdeaAskDto { conditions: vec!["gout".to_owned()], allergens: vec![Allergen::Milk], without: vec!["potato".to_owned(), "coriander".to_owned()], ..IdeaAskDto::default() };
    let mut advised = 0;
    let mut by_chance = 0;
    let plain = kitchen();
    for seed in 0..400 {
        by_chance += usize::from(dish(&plain, &IdeaAskDto::default(), seed, Locale::En).expect("a dish").ask.parts.iter().any(|part| part.food == "lau"));
        let found = dish(&snapshot, &question, seed, Locale::En).expect("a dish");
        let foods: Vec<&str> = found.ask.parts.iter().map(|part| part.food.as_str()).collect();
        assert!(!foods.iter().any(|slug| ["chingri", "doi", "potato", "coriander"].contains(slug)), "{foods:?}");
        assert!(found.recipe.ingredients.iter().all(|line| line.food.as_deref() != Some("coriander")));
        advised += usize::from(found.why.iter().any(|why| why.reason == IdeaReason::Advised));
    }
    assert!(advised > by_chance, "{advised} against {by_chance}");
}

#[test]
fn time_meal_and_what_is_at_home_are_kept_to() {
    let snapshot = kitchen();
    let quick = IdeaAskDto { minutes: Some(20), kind: Some(RecipeKind::Side), ..IdeaAskDto::default() };
    let at_home = IdeaAskDto { have: vec!["kakrol".to_owned()], ..IdeaAskDto::default() };
    let mut used = 0;
    for seed in 0..100 {
        let found = dish(&snapshot, &quick, seed, Locale::En).expect("a dish");
        assert!(found.recipe.card.minutes <= 20 && found.recipe.card.kind == RecipeKind::Side);
        used += usize::from(dish(&snapshot, &at_home, seed, Locale::En).expect("a dish").why.iter().any(|why| why.reason == IdeaReason::AtHome));
    }
    assert!(used > 15, "{used}");
    assert!(dish(&snapshot, &IdeaAskDto { minutes: Some(2), ..IdeaAskDto::default() }, 1, Locale::En).is_none());
    assert!(dish(&snapshot, &ask("no-such-mood"), 1, Locale::En).is_none());
}

#[test]
fn a_dish_seen_before_steps_back() {
    let snapshot = kitchen();
    let seen = IdeaAskDto { seen: vec!["soft-khichuri".to_owned()], ..ask("rainy") };
    let count = |question: &IdeaAskDto| (0..200).filter_map(|seed| dish(&snapshot, question, seed, Locale::En)).filter(|found| found.pattern == "soft-khichuri").count();
    assert!(count(&seen) * 5 < count(&ask("rainy")));
}

#[test]
fn an_odd_question_is_refused() {
    let snapshot = kitchen();
    let index = CatalogIndex::new(&snapshot, Locale::En);
    for odd in [IdeaAskDto { servings: 13, ..IdeaAskDto::default() }, IdeaAskDto { minutes: Some(0), ..IdeaAskDto::default() }, IdeaAskDto { seen: vec![String::new(); 41], ..IdeaAskDto::default() }] {
        assert!(idea(&index, &odd, 1, JUNE).is_err());
    }
}
