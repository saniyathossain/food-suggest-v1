//! Which fast is on or comes next, and its sehri and iftar times in one place. Where an official table is due, a day it lacks stays
//! empty here; `fast_calendar` works out the rest of the year and says so.
use crate::app::dtos::fasting::{FastDayDto, FastEventDto, FastSeasonAdminDto, FastingDto};
use crate::app::dtos::mode::DietModeDto;
use crate::app::enums::{FastMoment, Locale, SeasonStatus};
use crate::app::exceptions::AppError;
use crate::app::models::{diet_mode, fast_season};
use crate::app::services::fast_place::{moon, DayTimes, FastPlace, Table};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{self, add_days, days_between};
use crate::app::support::zone::Zone;

/// How far one correction may move the first day: the moon moves it by a day, so more than this is a typing mistake.
const MOST_DAYS_MOVED: i64 = 3;
/// A night's water count ends here when the end of sehri is not known: nobody who fasts drinks around noon.
const NOON: &str = "12:00";

/// A season with the mode it belongs to and its last day.
#[derive(Debug, Clone)]
pub struct Season<'snapshot> {
    pub mode: &'snapshot diet_mode::Model,
    pub season: &'snapshot fast_season::Model,
    pub last_day: String,
    /// the moon has been seen in the country itself
    pub confirmed: bool,
}

/// Now, on the clock of the place (Bangladesh's without one).
#[derive(Debug, Clone)]
pub struct Now {
    pub today: String,
    pub minute: u16,
    pub unix: i64,
}

impl Now {
    pub fn at(unix: i64, zone: &Zone) -> Self {
        let wall = zone.wall(unix);
        Self { today: wall.day, minute: wall.minute, unix }
    }

    pub fn of(place: Option<&FastPlace<'_>>) -> Self {
        Self::at(clock::now(), &place.map_or_else(Zone::dhaka, |item| item.zone.clone()))
    }
}

pub fn last_day(season: &fast_season::Model) -> String {
    add_days(&season.first_day, i64::from(season.days) - 1).unwrap_or_else(|| season.first_day.clone())
}

/// Which fast of the season a day is; None before the first one.
pub fn number_on(season: &fast_season::Model, day: &str) -> Option<i32> {
    let passed = days_between(&season.first_day, day).filter(|passed| *passed >= 0)?;
    i32::try_from(passed + 1).ok()
}

/// The season of an active mode that is on in a country, or else the next one, by the moon that country follows.
pub fn current<'snapshot>(index: &CatalogIndex<'snapshot>, country: &str, today: &str) -> Option<Season<'snapshot>> {
    let moon = moon(index, country);
    index
        .snapshot
        .fast_seasons
        .iter()
        .filter(|season| season.country_code == moon.country)
        .filter_map(|season| {
            let mode = index.snapshot.modes.iter().find(|mode| mode.active && mode.id == season.mode_id)?;
            let last_day = last_day(season);
            (last_day.as_str() >= today).then_some(Season { mode, season, last_day, confirmed: moon.is_own && season.status == SeasonStatus::Confirmed })
        })
        .min_by(|left, right| left.season.first_day.cmp(&right.season.first_day))
}

/// The moment the water of the night before a fast is counted up to. Midnight would cut that night in two.
fn water_ends(day: &str, place: Option<&FastPlace<'_>>, sehri_at: Option<&str>) -> String {
    let noon = || place.and_then(|item| item.zone.unix(day, NOON).map(|at| item.zone.wall(at).at));
    sehri_at.map(str::to_owned).or_else(noon).unwrap_or_else(|| format!("{day}T{NOON}:00"))
}

/// Every day of the season with its times, where there are any.
fn days(season: &Season<'_>, place: Option<&FastPlace<'_>>, table: &Table) -> Vec<(FastDayDto, Option<DayTimes>)> {
    (0..season.season.days)
        .filter_map(|offset| {
            let day = add_days(&season.season.first_day, i64::from(offset))?;
            let times = place.and_then(|item| item.season_times(&day, table));
            let shown = place.zip(times).map(|(item, times)| item.times_dto(&times));
            let row = FastDayDto {
                number: i32::from(offset) + 1,
                sehri_ends: shown.as_ref().map(|row| row.sehri_ends.clone()),
                fajr: shown.as_ref().map(|row| row.fajr.clone()),
                iftar: shown.as_ref().map(|row| row.iftar.clone()),
                sehri_at: shown.as_ref().map(|row| row.sehri_at.clone()),
                water_ends: water_ends(&day, place, shown.as_ref().map(|row| row.sehri_at.as_str())),
                iftar_at: shown.map(|row| row.iftar_at),
                day,
            };
            Some((row, times))
        })
        .collect()
}

/// Every sehri and iftar still ahead, the next one first.
pub fn upcoming(season: &Season<'_>, place: Option<&FastPlace<'_>>, table: &Table, now: &Now) -> Vec<FastEventDto> {
    let Some(place) = place else { return Vec::new() };
    let event = |kind: FastMoment, row: &FastDayDto, at: i64| {
        let wall = place.zone.wall(at);
        (at > now.unix).then(|| FastEventDto { kind, number: row.number, day: row.day.clone(), at: wall.at, time: wall.time })
    };
    days(season, Some(place), table)
        .iter()
        .filter_map(|(row, times)| times.map(|times| [event(FastMoment::Sehri, row, times.sehri), event(FastMoment::Iftar, row, times.iftar)]))
        .flatten()
        .flatten()
        .collect()
}

pub fn view(index: &CatalogIndex<'_>, season: &Season<'_>, place: Option<&FastPlace<'_>>, table: &Table, now: &Now) -> FastingDto {
    FastingDto {
        mode: season.mode.slug.clone(),
        name: index.text(&season.mode.name),
        hijri_year: season.season.hijri_year,
        first_day: season.season.first_day.clone(),
        last_day: season.last_day.clone(),
        confirmed: season.confirmed,
        today: number_on(season.season, &now.today),
        place: place.map(|item| item.dto(index)),
        method: place.filter(|item| !item.has_table).and_then(|item| item.method(index)),
        days: days(season, place, table).into_iter().map(|(row, _)| row).collect(),
        upcoming: upcoming(season, place, table, now),
        source: index.source(season.season.source_id),
        times_on: season.season.times_on.clone(),
    }
}

/// Gives the fasting mode's sehri and iftar meals the time that comes next. A slot's time is read as today's, so before the
/// evening of the first fast the meals stay without one.
pub fn fill(mode: &mut DietModeDto, events: &[FastEventDto], today: &str) {
    let near = |event: &&FastEventDto| days_between(today, &event.day).is_some_and(|days| days <= 1);
    if !events.first().is_some_and(|event| near(&event)) {
        return;
    }
    for kind in [FastMoment::Sehri, FastMoment::Iftar] {
        let Some(event) = events.iter().find(|event| event.kind == kind) else { continue };
        if let Some(slot) = mode.slots.iter_mut().find(|slot| slot.slug == kind.slot()) {
            slot.time = Some(event.time.clone());
        }
    }
}

/// Admin: a season and the days some district has no times for. `covered` = (day, districts with times that day).
pub fn admin_row(index: &CatalogIndex<'_>, season: &fast_season::Model, covered: &[(String, i64)]) -> Option<FastSeasonAdminDto> {
    let mode = index.snapshot.modes.iter().find(|mode| mode.id == season.mode_id)?;
    let bangla = CatalogIndex::new(index.snapshot, Locale::Bn);
    let districts = index.snapshot.districts.iter().filter(|item| item.country_code == season.country_code).count();
    let wanted = i64::try_from(districts).unwrap_or(i64::MAX);
    // a country without a table of its own lacks nothing: its times are worked out
    let missing_days = (0..if districts == 0 { 0 } else { season.days })
        .filter_map(|offset| add_days(&season.first_day, i64::from(offset)))
        .filter(|day| !covered.iter().any(|(date, count)| date == day && *count >= wanted))
        .collect();
    Some(FastSeasonAdminDto {
        id: season.id,
        country: season.country_code.clone(),
        mode_en: index.text(&mode.name),
        mode_bn: bangla.text(&mode.name),
        hijri_year: season.hijri_year,
        first_day: season.first_day.clone(),
        last_day: last_day(season),
        status: season.status,
        source: index.source(season.source_id),
        times_on: season.times_on.clone(),
        districts: u32::try_from(districts).unwrap_or(u32::MAX),
        missing_days,
    })
}

/// A new first day must be a real date, close to the one it replaces.
pub fn check_first_day(saved: &str, first_day: &str) -> Result<(), AppError> {
    let refuse = |message: &str| Err(AppError::field("first_day", message));
    if add_days(first_day, 0).as_deref() != Some(first_day) {
        return refuse("enter the date (YYYY-MM-DD)");
    }
    let moved = days_between(saved, first_day).unwrap_or(i64::MAX);
    if moved.abs() > MOST_DAYS_MOVED {
        return refuse("more than 3 days from the day saved now: check the date");
    }
    Ok(())
}
