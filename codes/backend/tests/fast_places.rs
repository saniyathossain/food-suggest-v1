//! Suhoor and iftar in other countries, over the seed itself: summer time, the far north, places a day off the sun, and whose moon a
//! country follows (no database).
use food_api::app::enums::{Locale, NightRule, SeasonStatus};
use food_api::app::models::{country, hijri_month, place, time_method};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::fast_calendar::Calendar;
use food_api::app::services::fast_place::{offered, DayTimes, FastPlace, Table, Wish};
use food_api::app::services::fast_times::Now;
use food_api::app::services::CatalogIndex;
use food_api::app::support::clock::{add_days, days_between};
use food_api::app::support::zone::Zone;
use serde_json::json;
use std::collections::{HashMap, HashSet};

const WORLD: &str = include_str!("../database/seeders/fasting_world.sql");
const PLACES: &str = include_str!("../database/seeders/places.sql");

fn quoted(line: &str) -> Vec<&str> {
    line.split('\'').skip(1).step_by(2).collect()
}

/// The rows of the city list.
fn lines() -> impl Iterator<Item = &'static str> {
    PLACES.split("$cities$").nth(1).expect("the list").lines()
}

fn places() -> HashMap<String, place::Model> {
    let rows = lines().map(|line| line.split('|').collect::<Vec<_>>()).map(|cells| place::Model {
        code: cells[0].to_owned(),
        country_code: cells[1].to_owned(),
        name: json!({ "en": cells[2] }),
        region: Some(cells[5].to_owned()).filter(|region| !region.is_empty()),
        latitude: cells[6].parse().expect("latitude"),
        longitude: cells[7].parse().expect("longitude"),
        timezone: cells[8].to_owned(),
        population: cells[9].parse().expect("people"),
        search: String::new(),
    });
    rows.map(|row| (row.code.clone(), row)).collect()
}

fn snapshot() -> CatalogSnapshot {
    let after_name = |line: &str| line.rsplit("), ").next().unwrap_or_default().to_owned();
    let methods = WORLD.lines().filter(|line| line.starts_with("  ('") && line.contains("4, 3, 3)")).map(|line| time_method::Model {
        slug: quoted(line)[0].to_owned(),
        name: json!({ "en": quoted(line)[2] }),
        fajr_angle: after_name(line).split(',').next().and_then(|angle| angle.parse().ok()).expect("angle"),
        sehri_care: 4,
        fajr_care: 3,
        iftar_care: 3,
        only_in: None,
    });
    let bangladesh = time_method::Model { slug: "bangladesh".to_owned(), name: json!({}), fajr_angle: 18.0, sehri_care: 4, fajr_care: 3, iftar_care: 3, only_in: Some("BD".to_owned()) };
    let countries = WORLD.lines().filter(|line| line.contains(", false, 1000, ")).zip(1..).map(|(line, id)| {
        let words = quoted(line.split(", false, 1000, ").nth(1).expect("method and moon"));
        country::Model { id, code: quoted(line)[0].to_owned(), name: json!({}), active: false, sort: 0, time_method: Some(words[0].to_owned()), moon: words[1].to_owned() }
    });
    let months = WORLD.lines().filter(|line| line.starts_with("  ('SA', 14")).zip(1..).map(|(line, id)| {
        let numbers: Vec<i16> = line.split(',').skip(1).take(2).map(|part| part.trim().parse().expect("number")).collect();
        hijri_month::Model { id, country_code: "SA".to_owned(), year: numbers[0], month: numbers[1], first_day: quoted(line)[1].to_owned(), status: SeasonStatus::Confirmed }
    });
    let home = country::Model { id: 1000, code: "BD".to_owned(), name: json!({}), active: true, sort: 0, time_method: Some("bangladesh".to_owned()), moon: "BD".to_owned() };
    CatalogSnapshot { countries: countries.chain([home]).collect(), time_methods: methods.chain([bangladesh]).collect(), hijri_months: months.collect(), ..CatalogSnapshot::default() }
}

/// "suhoor ends, Fajr, iftar" with their dates left out, and the rule that made the dawn.
fn times(code: &str, day: &str, wish: &Wish) -> Option<(String, Option<NightRule>, DayTimes)> {
    let (data, places) = (snapshot(), places());
    let index = CatalogIndex::new(&data, Locale::En);
    let place = FastPlace::new(&index, &places[code], wish).expect("a known clock");
    let found = place.calculated(day)?;
    let shown = place.times_dto(&found);
    Some((format!("{} {} {}", shown.sehri_ends, shown.fajr, shown.iftar), shown.night, found))
}

fn minutes(shown: &str, part: usize) -> i64 {
    let (hour, minute) = shown.split(' ').nth(part).and_then(|time| time.split_once(':')).expect("time");
    hour.parse::<i64>().expect("hour") * 60 + minute.parse::<i64>().expect("minute")
}

#[test]
fn every_place_has_a_clock_a_country_and_a_method() {
    let (data, places) = (snapshot(), places());
    let index = CatalogIndex::new(&data, Locale::En);
    assert_eq!((data.time_methods.len(), data.countries.len()), (10, 210));
    assert_eq!(places.len(), lines().count(), "a code stands twice");
    let clocks: HashSet<&str> = places.values().map(|row| row.timezone.as_str()).collect();
    assert_eq!(clocks.iter().filter(|name| Zone::named(name).is_none()).collect::<Vec<_>>(), Vec::<&&str>::new());
    for row in places.values() {
        assert!(data.countries.iter().any(|item| item.code == row.country_code), "{}", row.code);
        assert!(FastPlace::new(&index, row, &Wish::default()).is_some_and(|place| place.method(&index).is_some()), "{}", row.code);
    }
}

#[test]
fn the_makkah_months_are_whole() {
    let months = snapshot().hijri_months;
    assert_eq!(months.len(), 35);
    assert!(months.windows(2).all(|pair| matches!(days_between(&pair[0].first_day, &pair[1].first_day), Some(29 | 30))));
}

#[test]
fn a_time_jumps_by_an_hour_when_the_clocks_change() {
    // the last day before summer time and the first with it; Sydney goes the other way in April
    for (code, day, jump) in [("gb-london", "2027-03-27", 60), ("us-new-york-city", "2027-03-13", 60), ("au-sydney", "2027-04-03", -60)] {
        let (before, _, sun_before) = times(code, day, &Wish::default()).expect("times");
        let (after, _, sun_after) = times(code, &add_days(day, 1).expect("day"), &Wish::default()).expect("times");
        let moved = minutes(&after, 2) - minutes(&before, 2);
        assert!((moved - jump).abs() <= 3, "{code}: {before} then {after}");
        assert!(((sun_after.iftar - sun_before.iftar) / 60 - 1440).abs() <= 3, "{code}: the sun itself did not jump");
    }
}

#[test]
fn where_the_night_never_gets_dark_a_rule_stands_in_and_says_so() {
    let (middle, rule, careful) = times("no-oslo", "2027-06-21", &Wish::default()).expect("times");
    assert_eq!(rule, Some(NightRule::Middle));
    let (_, rule, later) = times("no-oslo", "2027-06-21", &Wish { night: Some(NightRule::Seventh), method: None }).expect("times");
    assert_eq!(rule, Some(NightRule::Seventh));
    assert!(careful.sehri < later.sehri, "the usual rule is the careful one: {middle}");
    // in winter there is a true first light again; the last seventh then stays within minutes of it
    let (_, rule, winter) = times("no-oslo", "2027-01-10", &Wish::default()).expect("times");
    assert_eq!(rule, None);
    let bound = times("no-oslo", "2027-01-10", &Wish { night: Some(NightRule::Seventh), method: None }).expect("times").2;
    assert!((0..=20 * 60).contains(&(bound.sehri - winter.sehri)), "{} minutes", (bound.sehri - winter.sehri) / 60);
    // near the equator the rule is never needed, whatever was chosen
    assert_eq!(times("my-kuala-lumpur", "2027-06-21", &Wish { night: Some(NightRule::Seventh), method: None }).expect("times").1, None);
}

#[test]
fn no_time_is_made_up_where_the_sun_stays_up_or_away() {
    assert!(times("no-tromso", "2027-06-21", &Wish::default()).is_none());
    assert!(times("no-tromso", "2027-12-21", &Wish::default()).is_none());
    assert!(times("no-tromso", "2027-03-21", &Wish::default()).is_some());
}

#[test]
fn suhoor_comes_before_iftar_on_every_day_everywhere() {
    let (data, places) = (snapshot(), places());
    let index = CatalogIndex::new(&data, Locale::En);
    // Tonga, Samoa and Kiribati keep a date the sun itself is a day behind
    for code in ["to-nuku-alofa", "ws-apia", "ki-tarawa", "nz-auckland", "us-honolulu", "us-anchorage", "us-fairbanks", "is-reykjavik", "cn-urumqi", "es-vigo", "in-kolkata", "np-kathmandu"] {
        let row = places.get(code).unwrap_or_else(|| panic!("{code} is not in the list"));
        let place = FastPlace::new(&index, row, &Wish::default()).expect("place");
        for offset in 0..365 {
            let day = add_days("2027-01-01", offset).expect("day");
            let Some(found) = place.calculated(&day) else { panic!("{code} {day}: no time") };
            let hours = (found.iftar - found.sehri) as f64 / 3600.0;
            assert!((5.0..=24.5).contains(&hours), "{code} {day}: a fast of {hours} hours");
            let noon = place.zone.unix(&day, "12:00").expect("noon");
            assert!(found.sehri < noon && noon < found.iftar + 3600 * 2, "{code} {day}: not this day's sun");
        }
    }
}

#[test]
fn an_iftar_after_midnight_is_still_ahead_on_the_next_date() {
    let (data, places) = (snapshot(), places());
    let index = CatalogIndex::new(&data, Locale::En);
    let place = FastPlace::new(&index, &places["is-reykjavik"], &Wish::default()).expect("place");
    let found = place.calculated("2027-06-21").expect("times");
    let shown = place.times_dto(&found);
    assert!(shown.iftar_at.starts_with("2027-06-22T00:"), "{}", shown.iftar_at);
    let now = Now::at(found.iftar - 60, &place.zone);
    assert_eq!(now.today, "2027-06-22");
    let calendar = Calendar::new(&index, "BD", Some(&place));
    let next = calendar.next(&["2027-06-21".to_owned(), "2027-06-24".to_owned()], &Table::new(), &now).expect("next");
    assert_eq!(next.day, "2027-06-21");
}

#[test]
fn a_country_with_its_own_table_offers_no_other_method() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let slugs = |code: &str| offered(&index, code).into_iter().map(|item| item.slug.as_str()).collect::<Vec<_>>();
    assert_eq!(slugs("BD"), ["bangladesh"]);
    assert_eq!(slugs("GB").len(), 9);
    assert!(!slugs("GB").contains(&"bangladesh"));
    // what is not offered in a country is not used there
    let wish = |slug: &str| Wish { method: Some(slug.to_owned()), night: None };
    let usual = times("gb-london", "2027-02-10", &Wish::default()).expect("times").0;
    assert_eq!(times("gb-london", "2027-02-10", &wish("bangladesh")).expect("times").0, usual);
    assert!(times("gb-london", "2027-02-10", &wish("north-america")).expect("times").2.sehri > times("gb-london", "2027-02-10", &Wish::default()).expect("times").2.sehri);
}

#[test]
fn a_borrowed_moon_is_only_expected() {
    let (data, places) = (snapshot(), places());
    let index = CatalogIndex::new(&data, Locale::En);
    let confirmed = |code: &str| {
        let place = FastPlace::new(&index, &places[code], &Wish::default()).expect("place");
        Calendar::new(&index, "BD", Some(&place)).day("2027-02-08", &Table::new()).lunar.map(|date| (date.month, date.day, date.confirmed))
    };
    assert_eq!(confirmed("sa-riyadh"), Some((9, 1, true)));
    assert_eq!(confirmed("gb-london"), Some((9, 1, false)));
    // India goes by the months of Bangladesh, which this list does not hold
    assert_eq!(confirmed("in-kolkata"), None);
}
