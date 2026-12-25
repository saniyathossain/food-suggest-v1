//! Food combinations over an in-memory snapshot: a food sees both directions of a pair, kinds order helpful first, filters and counts,
//! the cursor, a switched-off food hides its pairs, and a meal only reports pairs whose two foods are both in it.
use food_api::app::dtos::pairs::PairsQuery;
use food_api::app::enums::{FoodOrigin, Locale, PairKind};
use food_api::app::models::{food, food_category, food_pair};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::{pairs, CatalogIndex};
use serde_json::json;

fn text(en: &str) -> serde_json::Value {
    json!({ "en": en, "bn": format!("{en}-bn") })
}

fn snapshot() -> CatalogSnapshot {
    let food = |id: i32, slug: &str, active: bool| food::Model {
        id,
        slug: slug.to_owned(),
        category_id: 1,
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
    let pair = |id: i32, first: i32, second: i32, relation: PairKind, active: bool| food_pair::Model {
        id,
        first_food_id: first,
        second_food_id: second,
        relation,
        reason: text(&format!("reason {id}")),
        source_id: None,
        active,
    };
    CatalogSnapshot {
        categories: vec![food_category::Model { id: 1, slug: "x".to_owned(), name: text("Staples"), sort: 0, media_id: None }],
        foods: vec![food(1, "rice", true), food(2, "dal", true), food(3, "tea", true), food(4, "lemon", true), food(5, "hidden", false)],
        food_pairs: vec![
            pair(1, 1, 2, PairKind::PairsWell, true),
            pair(2, 2, 3, PairKind::KeepApart, true),
            pair(3, 2, 4, PairKind::BoostsAbsorption, true),
            pair(4, 1, 5, PairKind::PairsWell, true),
            pair(5, 1, 3, PairKind::AvoidTogether, false),
        ],
        ..CatalogSnapshot::default()
    }
}

#[test]
fn a_food_sees_its_pairs_from_either_end_helpful_kinds_first() {
    let snapshot = snapshot();
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let seen = pairs::for_food(&index, 2);
    let kinds: Vec<PairKind> = seen.iter().map(|item| item.relation).collect();
    assert_eq!(kinds, vec![PairKind::BoostsAbsorption, PairKind::PairsWell, PairKind::KeepApart]);
    assert_eq!(seen[0].with.slug, "lemon");
    assert_eq!(seen[1].with.slug, "rice");
    assert_eq!(seen[2].with.slug, "tea");
}

#[test]
fn a_switched_off_pair_or_food_is_left_out() {
    let snapshot = snapshot();
    let index = CatalogIndex::new(&snapshot, Locale::En);
    assert_eq!(pairs::for_food(&index, 1).len(), 1, "the inactive pair and the pair with a hidden food are gone");
}

#[test]
fn the_list_counts_every_kind_filters_and_pages() {
    let snapshot = snapshot();
    let page = pairs::page(&snapshot, &PairsQuery::default(), Locale::En).unwrap();
    assert_eq!(page.total, 3);
    assert_eq!(page.counts.iter().map(|item| item.count).sum::<u32>(), 3);
    let only = pairs::page(&snapshot, &PairsQuery { kind: Some("keep_apart|boosts_absorption".to_owned()), ..PairsQuery::default() }, Locale::En).unwrap();
    assert_eq!(only.total, 2);
    assert_eq!(only.counts.iter().map(|item| item.count).sum::<u32>(), 3, "counts ignore the kind filter");
    let first = pairs::page(&snapshot, &PairsQuery { limit: Some(2), ..PairsQuery::default() }, Locale::En).unwrap();
    assert_eq!(first.items.len(), 2);
    let cursor = first.next_cursor.expect("another page follows");
    let second = pairs::page(&snapshot, &PairsQuery { limit: Some(2), cursor: Some(cursor), ..PairsQuery::default() }, Locale::En).unwrap();
    assert_eq!(second.items.len(), 1);
    assert!(second.next_cursor.is_none());
    let lemon = pairs::page(&snapshot, &PairsQuery { q: Some("LEMON".to_owned()), ..PairsQuery::default() }, Locale::En).unwrap();
    assert_eq!(lemon.total, 1);
}

#[test]
fn a_food_filter_and_a_bad_word_are_checked() {
    let snapshot = snapshot();
    let tea = pairs::page(&snapshot, &PairsQuery { food: Some("tea".to_owned()), ..PairsQuery::default() }, Locale::En).unwrap();
    assert_eq!(tea.total, 1);
    assert!(pairs::page(&snapshot, &PairsQuery { food: Some("nothing".to_owned()), ..PairsQuery::default() }, Locale::En).is_err());
    assert!(pairs::page(&snapshot, &PairsQuery { kind: Some("friends".to_owned()), ..PairsQuery::default() }, Locale::En).is_err());
    assert!(pairs::page(&snapshot, &PairsQuery { sort: Some("random".to_owned()), ..PairsQuery::default() }, Locale::En).is_err());
}

#[test]
fn a_meal_only_reports_pairs_with_both_foods_in_it() {
    let snapshot = snapshot();
    let index = CatalogIndex::new(&snapshot, Locale::En);
    let notes = pairs::for_meal(&index, &[2, 3]);
    assert_eq!(notes.len(), 1);
    assert_eq!(notes[0].relation, PairKind::KeepApart);
    assert!(pairs::for_meal(&index, &[1, 3]).is_empty(), "the avoid_together pair between 1 and 3 is switched off");
}
