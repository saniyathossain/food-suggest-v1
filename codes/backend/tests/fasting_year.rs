//! Fasting all year: calculated times against the official table, which fasts fall on a day, and what a corrected moon moves (no
//! database; the lunar months and kinds of fast are read from the seed itself).
use food_api::app::enums::{FastKind, FastStance, Locale, Madhab, SeasonStatus};
use food_api::app::models::{country, district, fast_day, fast_day_note, fast_season, hijri_month, place, time_method};
use food_api::app::repositories::CatalogSnapshot;
use food_api::app::services::fast_calendar::{months_of, Calendar};
use food_api::app::services::fast_place::{FastPlace, Table, Wish};
use food_api::app::services::fast_times::Now;
use food_api::app::services::{hijri, CatalogIndex};
use food_api::app::support::clock::{add_days, days_between};
use food_api::app::support::zone::Zone;
use serde_json::json;
use std::collections::HashMap;

const OFFICIAL: &str = include_str!("../database/seeders/fast_times.sql");
const YEAR: &str = include_str!("../database/seeders/fasting_year.sql");

/// The values between single quotes, in order.
fn quoted(line: &str) -> Vec<&str> {
    line.split('\'').skip(1).step_by(2).collect()
}

fn method() -> time_method::Model {
    time_method::Model { slug: "bangladesh".to_owned(), name: json!({ "en": "Bangladesh" }), fajr_angle: 18.0, sehri_care: 4, fajr_care: 3, iftar_care: 3, only_in: Some("BD".to_owned()) }
}

fn months() -> Vec<hijri_month::Model> {
    YEAR.lines()
        .filter(|line| line.starts_with("  ('BD', "))
        .zip(1..)
        .map(|(line, id)| {
            let numbers: Vec<i16> = line.split(',').skip(1).take(2).map(|part| part.trim().parse().expect("number")).collect();
            hijri_month::Model { id, country_code: "BD".to_owned(), year: numbers[0], month: numbers[1], first_day: quoted(line)[1].to_owned(), status: SeasonStatus::Expected }
        })
        .collect()
}

fn kinds() -> Vec<fast_day::Model> {
    let number = |text: &str| text.trim().trim_end_matches("::smallint").parse::<i16>().ok();
    YEAR.lines()
        .filter(|line| line.contains(", 'lunar', ") || line.contains(", 'weekly', "))
        .zip(1..)
        .map(|(line, sort)| {
            let (words, cells) = (quoted(line), line.split(',').collect::<Vec<_>>());
            let stance = match words[2] {
                "forbidden" => FastStance::Forbidden,
                "obligatory" => FastStance::Obligatory,
                _ => FastStance::Sunnah,
            };
            let kind = if words[1] == "weekly" { FastKind::Weekly } else { FastKind::Lunar };
            fast_day::Model { slug: words[0].to_owned(), kind, weekday: number(cells[2]), month: number(cells[3]), first: number(cells[4]), last: number(cells[5]), pick: number(cells[6]), stance, name: json!({ "en": words[0] }), reason: json!({}), source_id: None, active: true, sort }
        })
        .collect()
}

fn dhaka() -> district::Model {
    district::Model { code: "dhaka".to_owned(), country_code: "BD".to_owned(), division: food_api::app::enums::Division::Dhaka, name: json!({ "en": "Dhaka" }), latitude: 23.81, longitude: 90.41, sort: 0 }
}

fn spot(code: &str, latitude: f64, longitude: f64) -> place::Model {
    place::Model { code: code.to_owned(), country_code: "BD".to_owned(), name: json!({ "en": code }), region: None, latitude, longitude, timezone: "Asia/Dhaka".to_owned(), population: 0, search: String::new() }
}

fn snapshot() -> CatalogSnapshot {
    CatalogSnapshot {
        countries: vec![country::Model { id: 1, code: "BD".to_owned(), name: json!({ "en": "Bangladesh" }), active: true, sort: 0, time_method: Some("bangladesh".to_owned()), moon: "BD".to_owned() }],
        districts: vec![dhaka()],
        hijri_months: months(),
        fast_days: kinds(),
        time_methods: vec![method()],
        ..CatalogSnapshot::default()
    }
}

fn slugs(day: &str) -> Vec<String> {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    Calendar::new(&index, "BD", None).fasts_on(day).iter().map(|fast| fast.slug.clone()).collect()
}

#[test]
fn a_calculated_time_is_never_looser_than_the_official_one() {
    let spots: HashMap<&str, place::Model> = OFFICIAL
        .lines()
        .filter(|line| line.contains("::double precision"))
        .map(|line| {
            let numbers: Vec<f64> = line.split(',').filter_map(|cell| cell.trim().strip_suffix("::double precision")?.parse().ok()).collect();
            (quoted(line)[0], spot(quoted(line)[0], numbers[0], numbers[1]))
        })
        .collect();
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let mut compared = 0;
    for line in OFFICIAL.lines().filter(|line| line.contains("'{")) {
        let cells = quoted(line);
        let place = FastPlace::new(&index, &spots[cells[0]], &Wish::default()).expect("place");
        let list = |text: &str| text.trim_matches(['{', '}']).split(',').map(str::to_owned).collect::<Vec<_>>();
        let (ends, prayers, sunsets) = (list(cells[1]), list(cells[2]), list(cells[3]));
        for (offset, ((end, prayer), sunset)) in ends.iter().zip(&prayers).zip(&sunsets).enumerate() {
            let day = add_days("2027-02-09", i64::try_from(offset).expect("offset")).expect("day");
            let ours = place.times_dto(&place.calculated(&day).expect("times"));
            assert!(!ours.official && ours.night.is_none());
            assert!(&ours.sehri_ends <= end, "{} {day}: sehri {} after {end}", cells[0], ours.sehri_ends);
            assert!(&ours.fajr >= prayer, "{} {day}: fajr {} before {prayer}", cells[0], ours.fajr);
            assert!(&ours.iftar >= sunset, "{} {day}: iftar {} before {sunset}", cells[0], ours.iftar);
            compared += 1;
        }
    }
    assert_eq!(compared, 1920);
}

#[test]
fn the_seed_has_whole_months_and_every_kind_of_fast() {
    let months = months();
    assert_eq!((months.len(), kinds().len()), (35, 11));
    assert!(months.windows(2).all(|pair| matches!(days_between(&pair[0].first_day, &pair[1].first_day), Some(29 | 30))));
}

#[test]
fn fasts_fall_on_their_days() {
    assert_eq!(slugs("2026-12-28"), ["monday"]);
    assert_eq!(slugs("2026-12-31"), ["thursday"]);
    assert!(slugs("2026-12-29").is_empty());
    // 13 Rajab 1448
    assert_eq!(slugs("2026-12-23"), ["ayyam-al-bid"]);
    // 9 Dhul Hijjah 1448, a Sunday
    assert_eq!(slugs("2027-05-16"), ["arafah", "dhul-hijjah-nine"]);
    assert_eq!(slugs("2027-06-16"), ["ashura"]);
}

#[test]
fn eid_and_tashriq_stand_alone_and_so_does_ramadan() {
    // 10 Dhul Hijjah 1448 is a Monday, and the 13th is both Thursday and one of the three white days
    assert_eq!(slugs("2027-05-17"), ["eid-al-adha"]);
    assert_eq!(slugs("2027-05-20"), ["tashriq"]);
    assert_eq!(slugs("2027-05-21"), ["ayyam-al-bid"]);
    assert_eq!(slugs("2027-03-10"), ["eid-al-fitr"]);
    assert_eq!(slugs("2027-02-15"), ["ramadan"]);
}

#[test]
fn beyond_the_known_months_there_is_no_fast() {
    // a Monday, but it might be a feast
    assert!(slugs("2035-01-01").is_empty());
}

#[test]
fn the_next_fast_is_one_the_person_keeps() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let row = spot("dhaka", 23.81, 90.41);
    let place = FastPlace::new(&index, &row, &Wish::default());
    let calendar = Calendar::new(&index, "BD", place.as_ref());
    let next = |today: &str, minute: u16, keep: &[&str]| {
        let kept = calendar.kept_days(today, keep);
        calendar.next(&kept, &Table::new(), &Now::at(Zone::dhaka().unix(today, "00:00").expect("moment") + i64::from(minute) * 60, &Zone::dhaka())).map(|day| day.day)
    };
    assert_eq!(next("2026-12-26", 600, &["thursday"]).as_deref(), Some("2026-12-31"));
    assert_eq!(next("2026-12-31", 600, &["thursday"]).as_deref(), Some("2026-12-31"));
    // after iftar the next Thursday
    assert_eq!(next("2026-12-31", 18 * 60, &["thursday"]).as_deref(), Some("2027-01-07"));
    // any six days of Shawwal: nobody knows which, so none is announced
    assert_eq!(next("2027-03-11", 0, &["shawwal-six", "ayyam-al-bid"]).as_deref(), Some("2027-03-22"));
    // who keeps none still fasts in Ramadan, and a forbidden day cannot be kept
    assert_eq!(next("2026-12-26", 0, &["eid-al-fitr"]).as_deref(), Some("2027-02-09"));
}

#[test]
fn a_school_speaks_only_after_a_scholar_has_read_it() {
    let mut data = snapshot();
    let note = |active: bool| fast_day_note::Model { fast_slug: "monday".to_owned(), madhab: Madhab::Hanafi, note: json!({ "en": "words" }), active, reviewed_by: None, reviewed_on: None };
    let shown = |data: &CatalogSnapshot, madhab: Option<Madhab>| {
        let index = CatalogIndex::new(data, Locale::En);
        let kinds = Calendar::new(&index, "BD", None).kinds("2026-12-26", madhab);
        kinds.into_iter().find(|fast| fast.slug == "monday").and_then(|fast| fast.note)
    };
    data.fast_day_notes = vec![note(false)];
    assert_eq!(shown(&data, Some(Madhab::Hanafi)), None);
    data.fast_day_notes = vec![note(true)];
    assert_eq!(shown(&data, Some(Madhab::Hanafi)).as_deref(), Some("words"));
    assert_eq!(shown(&data, Some(Madhab::Maliki)), None);
}

fn moved(months: &[hijri_month::Model], month: i16, first_day: &str) -> Result<Vec<(i16, String)>, String> {
    let ordered = months_of(months, "BD");
    let id = ordered.iter().find(|item| item.year == 1448 && item.month == month).expect("month").id;
    let changed = hijri::correct(&ordered, id, first_day, SeasonStatus::Confirmed).map_err(|error| error.to_string())?;
    Ok(changed.into_iter().map(|item| (item.month, item.first_day)).collect())
}

#[test]
fn a_corrected_moon_moves_only_what_must_move() {
    let mut months = months();
    let pair = |month: i16, day: &str| (month, day.to_owned());
    // Shaban 10 January, Ramadan 9 February (30 days), Shawwal 10 March (29 days)
    assert_eq!(moved(&months, 9, "2027-02-08").expect("moves"), [pair(9, "2027-02-08")]);
    // a day later Ramadan would have 28 days and Shaban 31: the neighbours give way, and Rajab behind them
    assert_eq!(moved(&months, 9, "2027-02-10").expect("moves"), [pair(9, "2027-02-10"), pair(10, "2027-03-11"), pair(8, "2027-01-11"), pair(7, "2026-12-12")]);
    months.iter_mut().filter(|item| item.month == 8).for_each(|item| item.status = SeasonStatus::Confirmed);
    assert!(moved(&months, 9, "2027-02-10").is_err());
    assert!(moved(&months, 9, "2027-02-20").is_err());
}

#[test]
fn ramadan_follows_the_moon() {
    let months = months();
    let ordered = months_of(&months, "BD");
    let id = |month: i16| ordered.iter().find(|item| item.year == 1448 && item.month == month).expect("month").id;
    let season = fast_season::Model { id: 1, mode_id: 2, country_code: "BD".to_owned(), hijri_year: 1448, first_day: "2027-02-09".to_owned(), days: 30, status: SeasonStatus::Expected, source_id: None, times_on: None };
    let after = |month: i16, day: &str| {
        let changed = hijri::correct(&ordered, id(month), day, SeasonStatus::Confirmed).expect("moves");
        hijri::seasons_after(&changed, &ordered, std::slice::from_ref(&season)).into_iter().map(|item| (item.first_day, item.days)).collect::<Vec<_>>()
    };
    assert_eq!(after(9, "2027-02-10"), [("2027-02-10".to_owned(), 30)]);
    // Eid is confirmed after 29 fasts
    assert_eq!(after(10, "2027-03-10"), [("2027-02-09".to_owned(), 29)]);
    assert!(after(10, "2027-03-11").is_empty());
}
