//! Checks an official table of suhoor and iftar times before it is saved: every district, the same days without a gap, times in
//! order, and each within a few minutes of where the sun is. One problem refuses the whole table.
use crate::app::dtos::ops::ImportIssueDto;
use crate::app::models::{district, fast_season, fast_time};
use crate::app::services::fast_times::last_day;
use crate::app::support::clock::{add_days, day_count, days_between, DHAKA_OFFSET_MINUTES};
use crate::app::support::csv;
use crate::app::support::sun::{minute_of, Spot, SunEvent};
use std::collections::{BTreeMap, BTreeSet};

pub const HEADER: [&str; 5] = ["district", "day", "suhoor_ends", "fajr", "iftar"];
/// The column's first name; tables made with it still load.
const OLD_COLUMN: &str = "sehri_ends";
/// A published time holds a few minutes of care and covers a whole district, so it may differ this much from the sun.
const MOST_MINUTES_OFF: f64 = 6.0;
/// The moon moves a season by a day; times this many days outside it belong to another year.
const DAYS_AROUND: i64 = 2;
const WHOLE_TABLE: u32 = 1;
const DAWN: SunEvent = SunEvent::FirstLight(18.0);

#[derive(Debug, Default)]
pub struct Checked {
    pub times: Vec<fast_time::Model>,
    pub issues: Vec<ImportIssueDto>,
    pub districts: usize,
    pub days: usize,
}

fn minutes(time: &str) -> Option<u16> {
    let (hour, minute) = time.split_once(':')?;
    let two_digits = |text: &str| text.len() == 2 && text.bytes().all(|byte| byte.is_ascii_digit());
    if !two_digits(hour) || !two_digits(minute) {
        return None;
    }
    let (hour, minute) = (hour.parse::<u16>().ok()?, minute.parse::<u16>().ok()?);
    (hour < 24 && minute < 60).then_some(hour * 60 + minute)
}

/// What is wrong with one time beside the sun (None = nothing).
fn against_the_sun(name: &str, time: u16, event: SunEvent, day: &str, place: &district::Model) -> Option<String> {
    let expected = minute_of(event, day_count(day)?, Spot { latitude: place.latitude, longitude: place.longitude }, DHAKA_OFFSET_MINUTES)?;
    let off = f64::from(time) - expected;
    (off.abs() > MOST_MINUTES_OFF).then(|| format!("{name} is {:.0} minutes from the sun's time for {}", off.abs(), place.code))
}

fn check_row(cells: &[String], places: &[&district::Model], season: &fast_season::Model) -> Result<fast_time::Model, String> {
    let [code, day, sehri_ends, fajr, iftar] = cells else {
        return Err(format!("needs {} columns: {}", HEADER.len(), HEADER.join(",")));
    };
    let place = places.iter().find(|item| &item.code == code).ok_or_else(|| format!("unknown district \"{code}\""))?;
    if add_days(day, 0).as_ref() != Some(day) {
        return Err(format!("\"{day}\" is not a date (YYYY-MM-DD)"));
    }
    let before = days_between(day, &season.first_day).unwrap_or(i64::MAX);
    let after = days_between(&last_day(season), day).unwrap_or(i64::MAX);
    if before > DAYS_AROUND || after > DAYS_AROUND {
        return Err(format!("{day} is outside this season"));
    }
    let (Some(ends), Some(prayer), Some(breaks)) = (minutes(sehri_ends), minutes(fajr), minutes(iftar)) else {
        return Err("times are HH:MM on the 24-hour clock".to_owned());
    };
    if !(ends < prayer && prayer < breaks) {
        return Err("suhoor must end before Fajr, and Fajr come before iftar".to_owned());
    }
    let off = against_the_sun("suhoor_ends", ends, DAWN, day, place)
        .or_else(|| against_the_sun("fajr", prayer, DAWN, day, place))
        .or_else(|| against_the_sun("iftar", breaks, SunEvent::Sunset, day, place));
    match off {
        Some(problem) => Err(problem),
        None => Ok(fast_time::Model { district_code: code.clone(), day: day.clone(), sehri_ends: sehri_ends.clone(), fajr: fajr.clone(), iftar: iftar.clone() }),
    }
}

/// Days missing between the first and the last one of the table, and districts that lack a day the others have.
fn gaps(by_district: &BTreeMap<&str, BTreeSet<&str>>, all_days: &BTreeSet<&str>, places: &[&district::Model]) -> Vec<String> {
    let mut found = Vec::new();
    if let (Some(first), Some(last)) = (all_days.first(), all_days.last()) {
        let span = days_between(first, last).unwrap_or(0);
        let absent = (0..=span).filter_map(|offset| add_days(first, offset)).filter(|day| !all_days.contains(day.as_str()));
        found.extend(absent.map(|day| format!("no times for {day}")));
    }
    for place in places {
        let have = by_district.get(place.code.as_str()).map_or(0, BTreeSet::len);
        if have < all_days.len() {
            found.push(format!("{} has {have} of {} days", place.code, all_days.len()));
        }
    }
    found
}

/// `Err` = the text is not such a table at all.
pub fn check(data: &str, districts: &[district::Model], season: &fast_season::Model) -> Result<Checked, String> {
    let mut lines = data.trim_start_matches('\u{feff}').lines().enumerate().filter(|(_, line)| !line.trim().is_empty());
    let header = lines.next().map(|(_, line)| csv::cells(line)).unwrap_or_default();
    let known = |(cell, name): (&String, &str)| cell == name || (name == HEADER[2] && cell == OLD_COLUMN);
    if header.len() != HEADER.len() || !header.iter().zip(HEADER).all(known) {
        return Err(format!("the first line must be {}", HEADER.join(",")));
    }
    let places: Vec<&district::Model> = districts.iter().filter(|item| item.country_code == season.country_code).collect();
    let mut checked = Checked::default();
    let mut seen: BTreeSet<(String, String)> = BTreeSet::new();
    for (position, line) in lines {
        let row = u32::try_from(position + 1).unwrap_or(u32::MAX);
        match check_row(&csv::cells(line), &places, season) {
            Err(message) => checked.issues.push(ImportIssueDto { row, message }),
            Ok(time) if !seen.insert((time.district_code.clone(), time.day.clone())) => {
                checked.issues.push(ImportIssueDto { row, message: format!("{} {} is in the table twice", time.district_code, time.day) });
            }
            Ok(time) => checked.times.push(time),
        }
    }
    let mut by_district: BTreeMap<&str, BTreeSet<&str>> = BTreeMap::new();
    for time in &checked.times {
        by_district.entry(&time.district_code).or_default().insert(&time.day);
    }
    let all_days: BTreeSet<&str> = checked.times.iter().map(|time| time.day.as_str()).collect();
    (checked.districts, checked.days) = (by_district.len(), all_days.len());
    if checked.times.is_empty() && checked.issues.is_empty() {
        return Err("the table has no rows".to_owned());
    }
    // a refused row leaves a gap of its own, so gaps are only named once every row is fine
    if checked.issues.is_empty() {
        checked.issues = gaps(&by_district, &all_days, &places).into_iter().map(|message| ImportIssueDto { row: WHOLE_TABLE, message }).collect();
    }
    Ok(checked)
}
