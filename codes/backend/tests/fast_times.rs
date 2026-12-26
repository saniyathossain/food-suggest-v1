//! Sehri and iftar times: what comes next at each hour, and what an import refuses (no database).
use food_api::app::dtos::mode::{DietModeBriefDto, DietModeDto, ModeSlotDto};
use food_api::app::enums::{DietModeKind, Division, FastMoment, Locale, SeasonStatus};
use food_api::app::models::{diet_mode, district, fast_season, fast_time};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::fast_times::{self, Now};
use food_api::app::services::{fast_import, CatalogIndex};
use serde_json::json;

fn place(code: &str, latitude: f64, longitude: f64) -> district::Model {
    district::Model { code: code.to_owned(), country_code: "BD".to_owned(), division: Division::Dhaka, name: json!({ "en": code, "bn": code }), latitude, longitude, sort: 0 }
}

fn season(days: i16) -> fast_season::Model {
    fast_season::Model { id: 1, mode_id: 2, country_code: "BD".to_owned(), hijri_year: 1448, first_day: "2027-02-09".to_owned(), days, status: SeasonStatus::Expected, source_id: None, times_on: None }
}

fn snapshot(days: i16) -> CatalogSnapshot {
    CatalogSnapshot {
        modes: vec![diet_mode::Model { id: 2, slug: "ramadan".to_owned(), kind: DietModeKind::ReligiousFast, name: json!({ "en": "Ramadan" }), summary: json!({}), window_text: None, unsure_note: None, active: true, sort: 0 }],
        fast_seasons: vec![season(days)],
        districts: vec![place("dhaka", 23.81, 90.41), place("sylhet", 24.90, 91.87)],
        ..CatalogSnapshot::default()
    }
}

fn time(day: &str, sehri_ends: &str, iftar: &str) -> fast_time::Model {
    fast_time::Model { district_code: "dhaka".to_owned(), day: day.to_owned(), sehri_ends: sehri_ends.to_owned(), fajr: "05:21".to_owned(), iftar: iftar.to_owned() }
}

/// (kind, number, time) of what comes next in a season of three days, the third without published times.
fn next(today: &str, minute: u16) -> Option<(FastMoment, i32, String)> {
    let data = snapshot(3);
    let index = CatalogIndex::new(&data, Locale::En);
    let season = fast_times::current(&index, "BD", today)?;
    let times = [time("2027-02-09", "05:18", "17:52"), time("2027-02-10", "05:17", "17:53")];
    fast_times::upcoming(&season, &times, Now { today, minute }).into_iter().next().map(|event| (event.kind, event.number, event.time))
}

#[test]
fn the_next_moment_follows_the_clock() {
    let sehri = |number: i32, time: &str| Some((FastMoment::Sehri, number, time.to_owned()));
    let iftar = |number: i32, time: &str| Some((FastMoment::Iftar, number, time.to_owned()));
    assert_eq!(next("2026-12-26", 600), sehri(1, "05:18"));
    assert_eq!(next("2027-02-09", 5 * 60 + 17), sehri(1, "05:18"));
    // the minute sehri ends it has ended
    assert_eq!(next("2027-02-09", 5 * 60 + 18), iftar(1, "17:52"));
    assert_eq!(next("2027-02-09", 17 * 60 + 52), sehri(2, "05:17"));
    // the last day has no published time: nothing is made up
    assert_eq!(next("2027-02-10", 18 * 60), None);
    assert_eq!(next("2027-02-12", 0), None);
}

#[test]
fn the_view_numbers_the_days_and_leaves_an_unpublished_one_empty() {
    let data = snapshot(3);
    let index = CatalogIndex::new(&data, Locale::En);
    let season = fast_times::current(&index, "BD", "2027-02-10").expect("season");
    let view = fast_times::view(&index, &season, data.districts.first(), &[time("2027-02-10", "05:17", "17:53")], Now { today: "2027-02-10", minute: 0 });
    assert_eq!((view.today, view.last_day.as_str(), view.days.len()), (Some(2), "2027-02-11", 3));
    assert_eq!((view.days[1].iftar.as_deref(), view.days[2].iftar.as_deref()), (Some("17:53"), None));
    assert_eq!(view.upcoming[0].at, "2027-02-10T05:17:00+06:00");
    let early = fast_times::view(&index, &season, None, &[], Now { today: "2026-12-26", minute: 0 });
    assert!(early.today.is_none() && early.upcoming.is_empty() && early.district.is_none());
}

#[test]
fn the_modes_meals_take_the_next_times() {
    let data = snapshot(3);
    let index = CatalogIndex::new(&data, Locale::En);
    let season = fast_times::current(&index, "BD", "2027-02-09").expect("season");
    let events = fast_times::upcoming(&season, &[time("2027-02-09", "05:18", "17:52"), time("2027-02-10", "05:17", "17:53")], Now { today: "2027-02-09", minute: 720 });
    let slot = |slug: &str| ModeSlotDto { slug: slug.to_owned(), name: String::new(), time: None, moment: String::new(), note: String::new() };
    let brief = DietModeBriefDto { slug: "ramadan".to_owned(), kind: DietModeKind::ReligiousFast, name: String::new(), summary: String::new(), window: None, needs_tier: false };
    let mut mode = DietModeDto { brief, slots: vec![slot("sehri"), slot("iftar"), slot("dinner")], tips: vec![], conditions: vec![], cautions: vec![] };
    // weeks before the first fast these are not today's meals
    fast_times::fill(&mut mode, &events, "2027-01-20");
    assert!(mode.slots.iter().all(|slot| slot.time.is_none()));
    fast_times::fill(&mut mode, &events, "2027-02-09");
    let times: Vec<Option<&str>> = mode.slots.iter().map(|slot| slot.time.as_deref()).collect();
    assert_eq!(times, [Some("05:17"), Some("17:52"), None]);
}

#[test]
fn a_first_day_moves_by_the_moon_and_not_by_a_typing_mistake() {
    let saved = season(30).first_day;
    assert!(fast_times::check_first_day(&saved, "2027-02-10").is_ok());
    assert!(fast_times::check_first_day(&saved, "2027-03-09").is_err());
    assert!(fast_times::check_first_day(&saved, "2027-02-30").is_err());
    assert!(fast_times::check_first_day(&saved, "10/02/2027").is_err());
}

#[test]
fn admin_sees_the_day_a_moved_season_lacks() {
    let mut data = snapshot(2);
    data.fast_seasons[0].first_day = "2027-02-10".to_owned();
    let index = CatalogIndex::new(&data, Locale::En);
    let covered = [("2027-02-09".to_owned(), 2), ("2027-02-10".to_owned(), 2), ("2027-02-11".to_owned(), 1)];
    let row = fast_times::admin_row(&index, &data.fast_seasons[0], &covered).expect("row");
    assert_eq!(row.missing_days, ["2027-02-11"]);
}

const TABLE: [&str; 4] = ["dhaka,2027-02-09,05:18,05:21,17:52", "dhaka,2027-02-10,05:17,05:20,17:53", "sylhet,2027-02-09,05:12,05:15,17:45", "sylhet,2027-02-10,05:11,05:14,17:46"];

/// The problems of the table above with one line replaced (an empty one = left out).
fn problems(line: usize, with: &str) -> Vec<String> {
    let mut rows = TABLE;
    rows[line] = with;
    let data = snapshot(30);
    let text = format!("district,day,suhoor_ends,fajr,iftar\n{}\n", rows.join("\n"));
    fast_import::check(&text, &data.districts, &data.fast_seasons[0]).expect("a table").issues.into_iter().map(|issue| format!("{}: {}", issue.row, issue.message)).collect()
}

#[test]
fn a_whole_table_passes_and_one_mistake_refuses_it() {
    assert_eq!(problems(0, TABLE[0]), Vec::<String>::new());
    let refused = |with: &str, words: &str| {
        let found = problems(1, with);
        assert_eq!(found.len(), 1, "{with}: {found:?}");
        assert!(found[0].contains(words), "{with}: {found:?}");
    };
    refused("dhaka,2027-02-10,05:17,05:20,17:35", "iftar is");
    // iftar written on the 12-hour clock
    refused("dhaka,2027-02-10,05:17,05:20,05:53", "iftar is");
    refused("dhaka,2027-02-10,05:17,05:20,05:19", "before iftar");
    refused("dhaka,2027-02-10,05:21,05:20,17:53", "before Fajr");
    refused("dhaka,2027-02-10,5:17,05:20,17:53", "HH:MM");
    refused("dhaka,2027-02-10,05:17,05:20", "columns");
    refused("dhakka,2027-02-10,05:17,05:20,17:53", "unknown district");
    refused("dhaka,2026-02-10,05:17,05:20,17:53", "outside this season");
    refused("dhaka,2027-02-30,05:17,05:20,17:53", "not a date");
    refused(TABLE[0], "twice");
    refused("", "dhaka has 1 of 2 days");
}

#[test]
fn something_else_is_not_a_table() {
    let data = snapshot(30);
    assert!(fast_import::check("name,age\nx,1", &data.districts, &data.fast_seasons[0]).is_err());
    assert!(fast_import::check("district,day,suhoor_ends,fajr,iftar\n", &data.districts, &data.fast_seasons[0]).is_err());
    assert!(fast_import::check(&format!("district,day,fajr,suhoor_ends,iftar\n{}\n", TABLE.join("\n")), &data.districts, &data.fast_seasons[0]).is_err());
}

#[test]
fn a_table_with_the_columns_first_name_still_loads() {
    let data = snapshot(30);
    let old = format!("district,day,sehri_ends,fajr,iftar\n{}\n", TABLE.join("\n"));
    let checked = fast_import::check(&old, &data.districts, &data.fast_seasons[0]).expect("a table");
    assert!(checked.issues.is_empty() && checked.times.len() == TABLE.len());
}
