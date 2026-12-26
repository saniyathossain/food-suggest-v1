//! The menus of a fasting mode: who gets which dish, what is said about the ones left out, and which meals come next (no database).
use food_api::app::dtos::fast_menu::{FastMenuDto, MenuDishInputDto, MenuMealDto};
use food_api::app::enums::{Allergen, DietModeKind, DishKind, Locale, MenuPart, Verdict};
use food_api::app::models::{condition, diet_mode, diet_mode_dish, diet_mode_slot, diet_mode_treat, food, food_allergen, food_category, food_rule, recipe, recipe_food};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::fast_place::DayTimes;
use food_api::app::services::fast_times::Now;
use food_api::app::support::zone::Zone;
use food_api::app::services::{fast_menu, fast_menu_admin, CatalogIndex};
use serde_json::{from_value, json, Value};
use std::collections::{BTreeMap, BTreeSet};

const MENUS: &str = include_str!("../database/seeders/fast_menus.sql");
const DIABETES: i32 = 1;
const PRESSURE: i32 = 2;
const RUTI: i32 = 1;
const RICE: i32 = 2;
const DATES: i32 = 3;
const PAPAYA: i32 = 4;
const SALT: i32 = 5;
const LENTIL: i32 = 6;
const SWEET: i32 = 7;
const JILAPI: i32 = 8;
const DAL_SOUP: i32 = 1;

fn text(en: &str) -> Value {
    json!({ "en": en, "bn": format!("{en}-bn") })
}

fn food_row(id: i32, slug: &str) -> food::Model {
    from_value(json!({ "id": id, "slug": slug, "category_id": 1, "name": text(slug), "country_code": null, "active": true, "media_id": null, "cutout_media_id": null, "gi": null, "gi_source_id": null, "subcategory_id": null, "origin": "local", "season": null })).expect("food")
}

fn rule(id: i32, condition_id: i32, food_id: i32, verdict: Verdict) -> food_rule::Model {
    food_rule::Model { id, condition_id, food_id, verdict, reason: text("because"), source_id: None, reviewed_by: None, reviewed_on: None }
}

fn row(id: i32, slot_id: i32, set_no: i16, part: MenuPart, food_id: i32, sort: i16) -> diet_mode_dish::Model {
    diet_mode_dish::Model { id, slot_id, set_no, part, food_id: Some(food_id), recipe_id: None, sort }
}

fn snapshot() -> CatalogSnapshot {
    let named = |id: i32, slug: &str| condition::Model { id, slug: slug.to_owned(), name: text(slug), summary: text(""), icon: String::new(), color: String::new(), media_id: None, active: true, sort: id, reviewed_by: None, reviewed_on: None };
    let slot = |id: i32, slug: &str| diet_mode_slot::Model { id, mode_id: 1, slug: slug.to_owned(), name: text(slug), time_hint: None, moment: text(""), note: text(""), sort: id };
    let soup: recipe::Model = from_value(json!({ "id": DAL_SOUP, "slug": "dal-soup", "kind": "main", "title": text("Dal soup"), "summary": text(""), "prep_minutes": 10, "cook_minutes": 25, "servings": 4, "difficulty": "easy", "ingredients": [], "steps": [], "tips": [], "media_id": null, "video_url": null, "video_channel": null, "published": true, "sort": 0 })).expect("recipe");
    let foods = [(RUTI, "ruti"), (RICE, "rice"), (DATES, "dates"), (PAPAYA, "papaya"), (SALT, "salt"), (LENTIL, "lentil"), (SWEET, "sweet"), (JILAPI, "jilapi")];
    CatalogSnapshot {
        conditions: vec![named(DIABETES, "diabetes"), named(PRESSURE, "pressure")],
        categories: vec![food_category::Model { id: 1, slug: "all".to_owned(), name: text("All"), sort: 0, media_id: None }],
        foods: foods.iter().map(|(id, slug)| food_row(*id, slug)).collect(),
        rules: vec![rule(1, DIABETES, DATES, Verdict::Limit), rule(2, PRESSURE, SALT, Verdict::Limit), rule(3, DIABETES, SWEET, Verdict::Avoid), rule(4, DIABETES, LENTIL, Verdict::Recommended)],
        food_allergens: vec![food_allergen::Model { food_id: RUTI, allergen: Allergen::Gluten }],
        modes: vec![diet_mode::Model { id: 1, slug: "ramadan".to_owned(), kind: DietModeKind::ReligiousFast, name: text("Ramadan"), summary: text(""), window_text: None, unsure_note: None, active: true, sort: 0 }],
        mode_slots: vec![slot(1, "sehri"), slot(2, "iftar"), slot(3, "dinner")],
        recipes: vec![soup],
        recipe_foods: vec![recipe_food::Model { recipe_id: DAL_SOUP, food_id: LENTIL, seasoning: false }, recipe_food::Model { recipe_id: DAL_SOUP, food_id: SALT, seasoning: true }],
        mode_dishes: vec![
            row(1, 1, 1, MenuPart::Staple, RUTI, 0),
            row(2, 1, 1, MenuPart::Staple, RICE, 1),
            row(3, 2, 1, MenuPart::Opener, DATES, 0),
            row(4, 2, 1, MenuPart::Opener, PAPAYA, 1),
            diet_mode_dish::Model { id: 5, slot_id: 2, set_no: 1, part: MenuPart::Staple, food_id: None, recipe_id: Some(DAL_SOUP), sort: 0 },
            row(6, 3, 1, MenuPart::Staple, RICE, 0),
            row(7, 1, 2, MenuPart::Staple, RICE, 0),
        ],
        mode_treats: vec![diet_mode_treat::Model { id: 1, mode_id: 1, food_id: JILAPI, judged_as: Some(SWEET), swap_food_id: Some(PAPAYA), swap_recipe_id: None, note: text("now and then"), sort: 0 }],
        ..CatalogSnapshot::default()
    }
}

fn menu(data: &CatalogSnapshot, conditions: &[i32], allergens: &[Allergen]) -> FastMenuDto {
    fast_menu::build(&CatalogIndex::new(data, Locale::En), &data.modes[0], conditions, allergens).expect("menu")
}

fn names(meal: &MenuMealDto) -> Vec<&str> {
    meal.dishes.iter().map(|dish| dish.brief.name.as_str()).collect()
}

#[test]
fn the_usual_dish_comes_first_and_the_rest_are_swaps() {
    let found = menu(&snapshot(), &[], &[]);
    let [sehri, iftar, dinner] = found.sets[0].as_slice() else { panic!("three meals") };
    assert_eq!((names(sehri), names(iftar), names(dinner)), (vec!["ruti"], vec!["dates", "Dal soup"], vec!["rice"]));
    assert_eq!(sehri.dishes[0].swaps[0].name, "rice");
    assert!(sehri.left_out.is_empty() && found.treats.len() == 1);
    assert_eq!(iftar.dishes[1].minutes, Some(35));
}

#[test]
fn a_dish_to_go_easy_on_gives_way_and_says_why() {
    let found = menu(&snapshot(), &[DIABETES], &[]);
    let iftar = &found.sets[0][1];
    assert_eq!(names(iftar), ["papaya", "Dal soup"]);
    assert_eq!((iftar.left_out[0].name.as_str(), iftar.left_out[0].condition.as_deref(), iftar.left_out[0].verdict), ("dates", Some("diabetes"), Verdict::Limit));
    // one good ingredient does not make the whole recipe "eat more"
    assert_eq!(iftar.dishes[1].verdict, Verdict::Allowed);
}

#[test]
fn an_allergy_keeps_a_dish_off_the_plate_and_out_of_the_swaps() {
    let found = menu(&snapshot(), &[], &[Allergen::Gluten]);
    let sehri = &found.sets[0][0];
    assert_eq!(names(sehri), ["rice"]);
    assert!(sehri.dishes[0].swaps.is_empty());
    assert_eq!((sehri.left_out[0].allergen, sehri.left_out[0].verdict), (Some(Allergen::Gluten), Verdict::Avoid));
}

#[test]
fn a_pinch_of_salt_is_a_tip_and_not_a_reason_to_leave_a_dish_out() {
    let mut data = snapshot();
    let soup = menu(&data, &[PRESSURE], &[]).sets[0][1].dishes[1].clone();
    assert_eq!((soup.brief.name.as_str(), soup.ease), ("Dal soup", vec!["salt".to_owned()]));
    // to be avoided altogether, it does count
    data.rules.push(rule(9, PRESSURE, SALT, Verdict::Avoid));
    assert_eq!(names(&menu(&data, &[PRESSURE], &[]).sets[0][1]), ["dates"]);
}

#[test]
fn a_meal_is_not_empty_while_something_may_be_eaten_a_little() {
    let mut data = snapshot();
    data.rules.push(rule(9, DIABETES, RICE, Verdict::Limit));
    let dinner = menu(&data, &[DIABETES], &[]).sets[0][2].clone();
    assert_eq!((names(&dinner), dinner.dishes[0].verdict), (vec!["rice"], Verdict::Limit));
    assert!(dinner.left_out.is_empty(), "it is on the plate, so it was not left out");
    data.rules.push(rule(10, PRESSURE, RICE, Verdict::Avoid));
    assert!(menu(&data, &[DIABETES, PRESSURE], &[]).sets[0][2].dishes.is_empty(), "what must be avoided is never served");
}

#[test]
fn a_treat_is_judged_like_its_kin() {
    assert!(menu(&snapshot(), &[DIABETES], &[]).treats.is_empty());
    assert_eq!(menu(&snapshot(), &[PRESSURE], &[]).treats[0].swap.name, "papaya");
}

#[test]
fn a_food_switched_off_and_a_hidden_recipe_are_not_served() {
    let mut data = snapshot();
    data.foods[0].active = false;
    data.recipes[0].published = false;
    let found = menu(&data, &[], &[]);
    assert_eq!((names(&found.sets[0][0]), names(&found.sets[0][1])), (vec!["rice"], vec!["dates"]));
}

/// The next meals as "sehri 2" on a fast of three days.
fn next(today: Option<i32>, minute: u16, with_times: bool) -> Vec<String> {
    let mut found = menu(&snapshot(), &[], &[]);
    let at = |time: &str| Zone::dhaka().unix("2027-02-09", time).expect("moment");
    let times = DayTimes { sehri: at("05:18"), fajr: at("05:24"), iftar: at("17:52"), official: true, night: None };
    let now = Now::at(at("00:00") + i64::from(minute) * 60, &Zone::dhaka());
    fast_menu::follow(&mut found, 3, today, with_times.then_some(times), &now);
    found.next.iter().map(|step| format!("{} {}", step.slot, step.number)).collect()
}

#[test]
fn the_next_three_meals_follow_the_clock() {
    let first_day = ["sehri 1", "iftar 1", "dinner 1"];
    assert_eq!(next(None, 23 * 60, true), first_day, "before the fast begins");
    assert_eq!(next(Some(1), 0, true), first_day);
    assert_eq!(next(Some(1), 5 * 60 + 18, true), ["iftar 1", "dinner 1", "sehri 2"]);
    assert_eq!(next(Some(1), 17 * 60 + 52, true), ["dinner 1", "sehri 2", "iftar 2"]);
    assert_eq!(next(Some(3), 23 * 60, true), ["dinner 3"], "nothing after the last fast");
    // without a place no time is known: iftar counts as over once it is over everywhere
    assert_eq!(next(Some(1), 17 * 60 + 52, false), ["iftar 1", "dinner 1", "sehri 2"]);
    assert_eq!(next(Some(1), 19 * 60, false), ["dinner 1", "sehri 2", "iftar 2"]);
}

#[test]
fn a_part_that_could_leave_somebody_with_nothing_is_named() {
    let mut data = snapshot();
    let gaps = |data: &CatalogSnapshot| fast_menu_admin::gaps(&CatalogIndex::new(data, Locale::En), &data.modes[0]).len();
    assert_eq!(gaps(&data), 0);
    data.mode_dishes.retain(|dish| dish.id != 2);
    assert_eq!(gaps(&data), 1, "ruti alone is nothing for a gluten allergy");
}

#[test]
fn dishes_move_and_join_within_their_part() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let moved = fast_menu_admin::moved(&data.mode_dishes, 2, 0).expect("moved");
    assert_eq!(moved.iter().map(|dish| (dish.id, dish.sort)).collect::<Vec<_>>(), [(2, 0), (1, 1)]);
    let input = |set: i16, slug: &str| MenuDishInputDto { slot: "sehri".to_owned(), set, part: MenuPart::Staple, kind: DishKind::Food, slug: slug.to_owned() };
    assert_eq!(fast_menu_admin::new_row(&index, &data.modes[0], &input(1, "papaya")).expect("row").sort, 2);
    assert!(fast_menu_admin::new_row(&index, &data.modes[0], &input(1, "rice")).is_err(), "already there");
    assert!(fast_menu_admin::new_row(&index, &data.modes[0], &input(9, "rice")).is_err(), "no such menu");
    assert!(fast_menu_admin::new_row(&index, &data.modes[0], &input(1, "nothing")).is_err(), "no such food");
}

#[test]
fn the_seed_has_ten_whole_menus() {
    let mut parts: BTreeMap<(String, i16), BTreeSet<String>> = BTreeMap::new();
    for line in MENUS.lines().filter(|line| ["  ('sehri'", "  ('iftar'", "  ('dinner'"].iter().any(|start| line.starts_with(start))) {
        let fields: Vec<&str> = line.trim().trim_start_matches('(').split(", ").map(|field| field.trim_matches('\'')).collect();
        parts.entry((fields[0].to_owned(), fields[1].parse().expect("menu number"))).or_default().insert(fields[2].to_owned());
    }
    assert_eq!(parts.len(), 30);
    for ((slot, number), found) in &parts {
        let wanted: &[&str] = if slot == "iftar" { &["opener", "drink", "staple", "side", "fruit"] } else { &["drink", "staple", "protein"] };
        assert!(wanted.iter().all(|part| found.contains(*part)), "{slot} {number} lacks a part: {found:?}");
    }
}
