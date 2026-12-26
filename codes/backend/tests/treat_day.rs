//! The treat day: which favourites a person is offered, who is asked to see a doctor, and which day it is (no database).
use food_api::app::dtos::treat_day::{TreatDayDto, TreatDayInputDto};
use food_api::app::enums::{Allergen, CautionBasis, DietModeKind, Locale, Pregnancy, SeasonStatus, TreatMeal, Verdict};
use food_api::app::models::{condition, country, diet_mode, fast_season, food, food_allergen, food_category, food_rule, medicine_generic, profile, recipe, recipe_food, treat_ask_first, treat_dish};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::diet_mode::Facts;
use food_api::app::services::{fast_times, treat_admin, treat_day, CatalogIndex};
use food_api::app::support::clock::current_year;
use serde_json::{from_value, json, Value};

const SEED: &str = include_str!("../database/seeders/treat_day.sql");
const DIABETES: i32 = 1;
const PRESSURE: i32 = 2;
const KACCHI: i32 = 1;
const BIRYANI: i32 = 2;
const JILAPI: i32 = 3;
const CAKE: i32 = 4;
const FISH: i32 = 5;
const APPLE: i32 = 6;
const FISH_DISH: i32 = 1;
const FRUIT_DISH: i32 = 2;
const INSULIN: i32 = 7;

fn text(en: &str) -> Value {
    json!({ "en": en, "bn": format!("{en}-bn") })
}

fn food_row(id: i32, slug: &str) -> food::Model {
    from_value(json!({ "id": id, "slug": slug, "category_id": 1, "name": text(slug), "country_code": null, "active": true, "media_id": null, "cutout_media_id": null, "gi": null, "gi_source_id": null, "subcategory_id": null, "origin": "local", "season": null })).expect("food")
}

fn recipe_row(id: i32, slug: &str) -> recipe::Model {
    from_value(json!({ "id": id, "slug": slug, "kind": "main", "title": text(slug), "summary": text(""), "prep_minutes": 10, "cook_minutes": 5, "servings": 4, "difficulty": "easy", "ingredients": [], "steps": [], "tips": [], "media_id": null, "video_url": null, "video_channel": null, "published": true, "sort": 0 })).expect("recipe")
}

fn rule(id: i32, condition_id: i32, food_id: i32, verdict: Verdict) -> food_rule::Model {
    food_rule::Model { id, condition_id, food_id, verdict, reason: text("because"), source_id: None, reviewed_by: None, reviewed_on: None }
}

fn favourite(id: i32, food_id: i32, judged_as: Option<i32>, is_main: bool, swap_recipe_id: i32) -> treat_dish::Model {
    treat_dish::Model { id, food_id, judged_as, is_main, allergens: json!([]), beside_recipe_id: None, swap_recipe_id, sort: i16::try_from(id).expect("small"), active: true }
}

fn snapshot() -> CatalogSnapshot {
    let named = |id: i32, slug: &str| condition::Model { id, slug: slug.to_owned(), name: text(slug), summary: text(""), icon: String::new(), color: String::new(), media_id: None, active: true, sort: id, reviewed_by: None, reviewed_on: None };
    let foods = [(KACCHI, "kacchi"), (BIRYANI, "biryani"), (JILAPI, "jilapi"), (CAKE, "cake"), (FISH, "fish"), (APPLE, "apple")];
    let mut kacchi = favourite(1, KACCHI, Some(BIRYANI), true, FISH_DISH);
    kacchi.allergens = json!(["milk"]);
    kacchi.beside_recipe_id = Some(FRUIT_DISH);
    CatalogSnapshot {
        countries: vec![country::Model { id: 1, code: "BD".to_owned(), name: text("Bangladesh"), active: true, sort: 0, time_method: None, moon: "BD".to_owned() }],
        conditions: vec![named(DIABETES, "diabetes"), named(PRESSURE, "pressure")],
        categories: vec![food_category::Model { id: 1, slug: "all".to_owned(), name: text("All"), sort: 0, media_id: None }],
        foods: foods.iter().map(|(id, slug)| food_row(*id, slug)).collect(),
        // nobody has judged cake for diabetes, nor jilapi for blood pressure
        rules: vec![rule(1, DIABETES, BIRYANI, Verdict::Limit), rule(2, PRESSURE, BIRYANI, Verdict::Limit), rule(3, DIABETES, JILAPI, Verdict::Avoid), rule(4, PRESSURE, CAKE, Verdict::Limit)],
        food_allergens: vec![food_allergen::Model { food_id: FISH, allergen: Allergen::Fish }, food_allergen::Model { food_id: CAKE, allergen: Allergen::Egg }],
        modes: vec![diet_mode::Model { id: 1, slug: "ramadan".to_owned(), kind: DietModeKind::ReligiousFast, name: text("Ramadan"), summary: text(""), window_text: None, unsure_note: None, active: true, sort: 0 }],
        fast_seasons: vec![fast_season::Model { id: 1, mode_id: 1, country_code: "BD".to_owned(), hijri_year: 1448, first_day: "2027-02-09".to_owned(), days: 30, status: SeasonStatus::Expected, source_id: None, times_on: None }],
        recipes: vec![recipe_row(FISH_DISH, "fish-dish"), recipe_row(FRUIT_DISH, "fruit-dish")],
        recipe_foods: vec![recipe_food::Model { recipe_id: FISH_DISH, food_id: FISH, seasoning: false }, recipe_food::Model { recipe_id: FRUIT_DISH, food_id: APPLE, seasoning: false }],
        generics: vec![from_value::<medicine_generic::Model>(json!({ "id": INSULIN, "slug": "insulin", "name": "Insulin", "group_name": text("Insulin"), "food_timing": "any", "how_to_take": text(""), "source_id": null, "label_set_id": null, "label_synced": null, "label_text": null, "active": true, "media_id": null })).expect("generic")],
        treat_dishes: vec![kacchi, favourite(2, JILAPI, None, false, FRUIT_DISH), favourite(3, CAKE, None, false, FRUIT_DISH)],
        treat_ask_first: vec![treat_ask_first::Model { id: 1, basis: CautionBasis::Pregnancy, key: "pregnant".to_owned() }, treat_ask_first::Model { id: 2, basis: CautionBasis::Generic, key: "insulin".to_owned() }],
        ..CatalogSnapshot::default()
    }
}

/// Somebody `age` years old whose treat day is Friday.
fn person(age: Option<i32>, allergens: &[Allergen]) -> profile::Model {
    from_value(json!({
        "id": 1, "user_id": 1, "name": "Test", "relation": "me", "birth_year": age.map(|age| current_year() - age), "gender": "female", "country": "BD",
        "pregnancy": "none", "mode": "everyday", "allergies": [], "surgeries": [], "sort": 0, "allergens": allergens, "treat_weekday": 5
    }))
    .expect("profile")
}

fn facts<'person>(condition_ids: &'person [i32], pregnancy: Pregnancy, generic_ids: &'person [i32]) -> Facts<'person> {
    Facts { condition_ids, pregnancy, age_group: None, generic_ids }
}

fn view(person: &profile::Model, conditions: &[i32]) -> TreatDayDto {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    treat_day::view(&index, person, &facts(conditions, Pregnancy::None, &[]), None, "2026-12-26").expect("an adult")
}

fn plates(treat: &TreatDayDto) -> Vec<&str> {
    treat.plates.iter().map(|plate| plate.slug.as_str()).collect()
}

#[test]
fn a_food_nobody_judged_is_not_offered() {
    let healthy = view(&person(Some(40), &[]), &[]);
    assert_eq!(plates(&healthy), ["kacchi", "jilapi", "cake"]);
    let diabetes = view(&person(Some(40), &[]), &[DIABETES]);
    assert_eq!((plates(&diabetes), diabetes.plates[0].verdict), (vec!["kacchi"], Verdict::Limit));
    assert_eq!((diabetes.left_out[0].name.as_str(), diabetes.left_out[0].condition.as_deref()), ("jilapi", Some("diabetes")));
    assert_eq!((diabetes.unchecked[0].name.as_str(), diabetes.unchecked[0].conditions.as_slice()), ("cake", ["diabetes".to_owned()].as_slice()));
    // cake has a rule for pressure, but not for diabetes: one is not enough; avoid is said before "not checked"
    let both = view(&person(Some(40), &[]), &[DIABETES, PRESSURE]);
    assert_eq!((plates(&both), both.left_out.len(), both.unchecked.len()), (vec!["kacchi"], 1, 1));
}

#[test]
fn an_allergy_always_wins() {
    let milk = view(&person(Some(40), &[Allergen::Milk]), &[DIABETES]);
    assert!(milk.plates.is_empty());
    assert!(milk.left_out.iter().any(|item| item.name == "kacchi" && item.allergen == Some(Allergen::Milk) && item.condition.is_none()));
    assert_eq!(milk.lighter[0].slug, "fish-dish");
    let fish = view(&person(Some(40), &[Allergen::Fish]), &[]);
    assert_eq!(fish.plates[0].lighter.as_ref().map(|recipe| recipe.slug.as_str()), Some("fruit-dish"), "another lighter dish stands in");
    assert!(fish.lighter.iter().all(|recipe| recipe.slug != "fish-dish"));
}

#[test]
fn the_meal_and_their_pick_decide_what_leads() {
    let mut own = person(Some(40), &[]);
    own.treat_meal = TreatMeal::Evening;
    assert_eq!(plates(&view(&own, &[])), ["jilapi", "cake", "kacchi"]);
    own.treat_food_id = Some(CAKE);
    let picked = view(&own, &[]);
    assert_eq!((plates(&picked)[0], picked.dish.as_deref()), ("cake", Some("cake")));
    // a pick that stops suiting them is no longer served
    assert_eq!(plates(&view(&own, &[DIABETES])), ["kacchi"]);
}

#[test]
fn nobody_under_18_sees_it_and_an_unknown_age_is_asked_for() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let own = facts(&[], Pregnancy::None, &[]);
    assert!(treat_day::view(&index, &person(Some(17), &[]), &own, None, "2026-12-26").is_none());
    let unknown = view(&person(None, &[]), &[]);
    assert!(unknown.needs_birth_year && !unknown.on && unknown.plates.is_empty() && unknown.next.is_none());
    let input = |asked: bool| TreatDayInputDto { weekday: Some(5), meal: TreatMeal::Lunch, dish: None, asked };
    let year = |age: i32| i16::try_from(current_year() - age).ok();
    assert!(treat_day::check(&index, year(17), &own, &input(true)).is_err());
    assert!(treat_day::check(&index, None, &own, &input(true)).is_err());
    assert!(treat_day::check(&index, year(18), &own, &input(false)).is_ok());
    assert!(!treat_day::check(&index, year(18), &own, &input(true)).unwrap(), "a yes given for nothing is not kept");
    assert!(treat_day::check(&index, year(40), &own, &TreatDayInputDto { weekday: Some(7), ..input(true) }).is_err());
}

#[test]
fn pregnancy_and_insulin_ask_a_doctor_first() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let mut own = person(Some(30), &[]);
    let input = |asked: bool| TreatDayInputDto { weekday: Some(5), meal: TreatMeal::Lunch, dish: None, asked };
    for reasons in [facts(&[], Pregnancy::Pregnant, &[]), facts(&[], Pregnancy::None, &[INSULIN])] {
        own.treat_asked = false;
        // it was on before the reason came up: nothing is served until they say they asked
        let waiting = treat_day::view(&index, &own, &reasons, None, "2026-12-26").expect("adult");
        assert!(waiting.on && waiting.ask_first.len() == 1 && waiting.plates.is_empty() && waiting.lighter.is_empty() && waiting.next.is_none());
        assert!(treat_day::check(&index, own.birth_year, &reasons, &input(false)).is_err());
        assert!(treat_day::check(&index, own.birth_year, &reasons, &input(true)).unwrap());
        own.treat_asked = true;
        assert!(!treat_day::view(&index, &own, &reasons, None, "2026-12-26").expect("adult").plates.is_empty());
    }
}

#[test]
fn the_day_comes_every_week_and_can_move_once() {
    let day = |today: &str, moved: Option<(&str, &str)>| treat_day::next(5, moved, today, None).expect("a day");
    // 2027-01-01 is a Friday
    let usual = day("2026-12-26", None);
    assert_eq!((usual.day.as_str(), usual.is_today, usual.days.len()), ("2027-01-01", false, 7));
    assert_eq!((usual.days[0].as_str(), usual.days[6].as_str()), ("2026-12-29", "2027-01-04"));
    assert!(day("2027-01-01", None).is_today);
    let later = Some(("2027-01-01", "2027-01-03"));
    let moved = day("2027-01-02", later);
    assert_eq!((moved.day.as_str(), moved.regular_day.as_str()), ("2027-01-03", "2027-01-01"));
    assert_eq!(moved.days, ["2027-01-02", "2027-01-03", "2027-01-04"], "a day that is over is not offered");
    assert_eq!(day("2027-01-04", later).day, "2027-01-08", "the week after is as usual");
    let earlier = Some(("2027-01-01", "2026-12-30"));
    assert_eq!(day("2026-12-31", earlier).day, "2027-01-08", "it was had already");
}

#[test]
fn it_rests_during_the_fast() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let own = facts(&[], Pregnancy::None, &[]);
    let on = |today: &str| {
        let season = fast_times::current(&index, "BD", today);
        treat_day::view(&index, &person(Some(40), &[]), &own, season.as_ref(), today).expect("adult")
    };
    let before = on("2027-01-30");
    assert_eq!((before.next.expect("day").day.as_str(), before.rests_until), ("2027-02-05", None));
    // the fast is 9 February to 10 March; the Friday after it is 12 March
    for today in ["2027-02-06", "2027-02-20", "2027-03-05"] {
        let resting = on(today);
        assert_eq!((resting.next.expect("day").day.as_str(), resting.rests_until.as_deref()), ("2027-03-12", Some("2027-03-10")), "{today}");
    }
    // on the last fast no Friday is skipped any more: nothing to say
    assert_eq!(on("2027-03-10").rests_until, None);
}

#[test]
fn the_admin_sees_what_is_not_judged_and_can_reorder() {
    let mut data = snapshot();
    let seen = treat_admin::view(&CatalogIndex::new(&data, Locale::En));
    assert_eq!((seen.pairs, seen.missing), (6, 2));
    assert_eq!(seen.dishes[2].missing, ["diabetes"]);
    assert!(seen.gaps.is_empty());
    let order: Vec<i32> = treat_admin::moved(&data.treat_dishes, 3, 0).expect("moved").iter().map(|row| row.id).collect();
    assert_eq!(order, [3, 1, 2]);
    // with both dishes on "avoid" for diabetes, that person would have nothing
    data.rules.extend([rule(8, DIABETES, FISH, Verdict::Avoid), rule(9, DIABETES, APPLE, Verdict::Avoid)]);
    assert_eq!(treat_admin::view(&CatalogIndex::new(&data, Locale::En)).gaps, ["diabetes + diabetes", "diabetes + pressure"]);
}

#[test]
fn the_seed_names_a_known_allergen_for_each_favourite() {
    let rows: Vec<&str> = SEED.lines().filter(|line| line.starts_with("  ('")).collect();
    assert_eq!(rows.len(), 16);
    for line in rows {
        let list = &line[line.find('[').expect("list")..=line.find(']').expect("list")];
        assert!(serde_json::from_str::<Vec<Allergen>>(list).is_ok(), "{line}");
    }
}
