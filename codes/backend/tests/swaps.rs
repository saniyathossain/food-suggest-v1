//! Swaps over an in-memory snapshot: the food list says of every food whether its own page offers better choices, and the two agree.
use food_api::app::enums::{FoodOrigin, Locale, Verdict};
use food_api::app::models::{condition, food, food_category, food_rule};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::CatalogService;
use serde_json::json;

fn text(en: &str) -> serde_json::Value {
    json!({ "en": en, "bn": format!("{en}-bn") })
}

fn snapshot() -> CatalogSnapshot {
    let food = |id: i32, slug: &str, category_id: i32, active: bool| food::Model {
        id,
        slug: slug.to_owned(),
        category_id,
        name: text(slug),
        country_code: None,
        active,
        media_id: None,
        cutout_media_id: None,
        gi: None,
        gi_source_id: None,
        subcategory_id: None,
        origin: FoodOrigin::Local,
        season: None,
        cost_band: None,
        age_from_months: None,
    };
    let condition = |id: i32, slug: &str| condition::Model { id, slug: slug.to_owned(), name: text(slug), summary: text(""), icon: "circle".to_owned(), color: "#000000".to_owned(), media_id: None, active: true, sort: id, reviewed_by: None, reviewed_on: None };
    let rule = |id: i32, condition_id: i32, food_id: i32, verdict: Verdict| food_rule::Model { id, condition_id, food_id, verdict, reason: text("because"), source_id: None, reviewed_by: None, reviewed_on: None };
    let category = |id: i32, slug: &str| food_category::Model { id, slug: slug.to_owned(), name: text(slug), sort: id, media_id: None };
    CatalogSnapshot {
        categories: vec![category(1, "staples"), category(2, "sweets"), category(3, "fish")],
        foods: vec![
            food(1, "paratha", 1, true),
            food(2, "ruti", 1, true),
            food(3, "luchi", 1, true),
            food(4, "mishti", 2, true),
            food(5, "honey", 2, true),
            food(6, "hidden-fruit", 2, false),
            food(7, "ilish", 3, true),
            food(8, "dried-fish", 3, true),
        ],
        conditions: vec![condition(1, "diabetes"), condition(2, "hypertension")],
        rules: vec![
            rule(1, 1, 1, Verdict::Avoid),
            rule(2, 1, 2, Verdict::Recommended),
            rule(3, 1, 4, Verdict::Avoid),
            rule(4, 1, 5, Verdict::Limit),
            // good, but switched off
            rule(5, 1, 6, Verdict::Recommended),
            rule(6, 1, 7, Verdict::Recommended),
            // good for one condition and to be avoided with another
            rule(7, 1, 8, Verdict::Recommended),
            rule(8, 2, 8, Verdict::Avoid),
        ],
        ..CatalogSnapshot::default()
    }
}

#[test]
fn the_list_and_the_page_agree_on_which_foods_have_swaps() {
    let snapshot = snapshot();
    let list = CatalogService::search_foods(&snapshot, None, None, false, Locale::En);
    assert_eq!(list.len(), 7);
    for food in &list {
        let page = CatalogService::food(&snapshot, &food.slug, Locale::En).unwrap_or_else(|_| panic!("{} has a page", food.slug));
        assert_eq!(food.has_swaps, !page.swaps.is_empty(), "{}", food.slug);
    }
    let with: Vec<&str> = list.iter().filter(|food| food.has_swaps).map(|food| food.slug.as_str()).collect();
    // ruti and ilish are the only good ones of their groups, so nothing better stands beside them; sweets have none
    assert_eq!(with, vec!["paratha", "luchi", "dried-fish"]);
}
