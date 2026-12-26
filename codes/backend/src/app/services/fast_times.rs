//! Which fast is on or comes next, and its published sehri and iftar times for one district. A day without a published
//! time stays empty here; `fast_calendar` works out the rest of the year and says so.
use crate::app::dtos::fasting::{DistrictDto, FastDayDto, FastEventDto, FastSeasonAdminDto, FastingDto};
use crate::app::dtos::mode::DietModeDto;
use crate::app::enums::{FastMoment, Locale, SeasonStatus};
use crate::app::exceptions::AppError;
use crate::app::models::{diet_mode, district, fast_season, fast_time};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{add_days, days_between, DHAKA_OFFSET};

/// How far one correction may move the first day: the moon moves it by a day, so more than this is a typing mistake.
const MOST_DAYS_MOVED: i64 = 3;

/// A season with the mode it belongs to and its last day.
#[derive(Debug, Clone)]
pub struct Season<'snapshot> {
    pub mode: &'snapshot diet_mode::Model,
    pub season: &'snapshot fast_season::Model,
    pub last_day: String,
}

/// Now, on Bangladesh's clock.
#[derive(Debug, Clone, Copy)]
pub struct Now<'clock> {
    pub today: &'clock str,
    pub minute: u16,
}

/// A local time with its offset, to count down to on a device in any time zone.
pub fn moment(day: &str, time: &str) -> String {
    format!("{day}T{time}:00{DHAKA_OFFSET}")
}

impl Now<'_> {
    pub fn is_before(&self, day: &str, time: &str) -> bool {
        let clock = format!("{:02}:{:02}", self.minute / 60, self.minute % 60);
        (day, time) > (self.today, clock.as_str())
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

/// The season of an active mode that is on, or else the next one.
pub fn current<'snapshot>(index: &CatalogIndex<'snapshot>, country: &str, today: &str) -> Option<Season<'snapshot>> {
    index
        .snapshot
        .fast_seasons
        .iter()
        .filter(|season| season.country_code == country)
        .filter_map(|season| {
            let mode = index.snapshot.modes.iter().find(|mode| mode.active && mode.id == season.mode_id)?;
            let last_day = last_day(season);
            (last_day.as_str() >= today).then_some(Season { mode, season, last_day })
        })
        .min_by(|left, right| left.season.first_day.cmp(&right.season.first_day))
}

pub fn district_dto(index: &CatalogIndex<'_>, item: &district::Model) -> DistrictDto {
    DistrictDto { code: item.code.clone(), name: index.text(&item.name), division: item.division }
}

pub fn district<'snapshot>(index: &CatalogIndex<'snapshot>, code: &str) -> Option<&'snapshot district::Model> {
    index.snapshot.districts.iter().find(|item| item.code == code)
}

/// Every day of the season, with its times where they are published.
fn days(season: &Season<'_>, times: &[fast_time::Model]) -> Vec<FastDayDto> {
    (0..season.season.days)
        .filter_map(|offset| {
            let day = add_days(&season.season.first_day, i64::from(offset))?;
            let found = times.iter().find(|row| row.day == day);
            Some(FastDayDto {
                number: i32::from(offset) + 1,
                sehri_ends: found.map(|row| row.sehri_ends.clone()),
                fajr: found.map(|row| row.fajr.clone()),
                iftar: found.map(|row| row.iftar.clone()),
                day,
            })
        })
        .collect()
}

/// Every sehri and iftar still ahead, the next one first.
pub fn upcoming(season: &Season<'_>, times: &[fast_time::Model], now: Now<'_>) -> Vec<FastEventDto> {
    let event = |kind: FastMoment, item: &FastDayDto, time: &Option<String>| {
        let time = time.clone()?;
        now.is_before(&item.day, &time).then(|| FastEventDto { kind, number: item.number, day: item.day.clone(), at: moment(&item.day, &time), time })
    };
    days(season, times)
        .iter()
        .flat_map(|item| [event(FastMoment::Sehri, item, &item.sehri_ends), event(FastMoment::Iftar, item, &item.iftar)])
        .flatten()
        .collect()
}

pub fn view(index: &CatalogIndex<'_>, season: &Season<'_>, place: Option<&district::Model>, times: &[fast_time::Model], now: Now<'_>) -> FastingDto {
    FastingDto {
        mode: season.mode.slug.clone(),
        name: index.text(&season.mode.name),
        hijri_year: season.season.hijri_year,
        first_day: season.season.first_day.clone(),
        last_day: season.last_day.clone(),
        confirmed: season.season.status == SeasonStatus::Confirmed,
        today: number_on(season.season, now.today),
        district: place.map(|item| district_dto(index, item)),
        days: days(season, times),
        upcoming: upcoming(season, times, now),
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
    let missing_days = (0..season.days)
        .filter_map(|offset| add_days(&season.first_day, i64::from(offset)))
        .filter(|day| !covered.iter().any(|(date, count)| date == day && *count >= wanted))
        .collect();
    Some(FastSeasonAdminDto {
        id: season.id,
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
