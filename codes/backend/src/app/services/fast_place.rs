//! Suhoor, Fajr and iftar of a day in one place. Where an official table exists it always wins; elsewhere the times are worked out from
//! the sun by the method of the country, or the one the person chose, with minutes of care: suhoor early, iftar late.
use crate::app::dtos::fasting::PlaceDto;
use crate::app::dtos::fasting_year::{DayTimesDto, TimeMethodDto};
use crate::app::enums::NightRule;
use crate::app::models::{country, fast_time, place, time_method};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::day_count;
use crate::app::support::sun::{minutes_utc, Spot, SunEvent};
use crate::app::support::zone::Zone;
use std::collections::HashMap;

/// The official rows of one district by day.
pub type Table = HashMap<String, fast_time::Model>;

const DAY_MINUTES: i64 = 1440;
/// From here to the poles the nights of summer may never get fully dark, so people may choose the rule.
pub const FAR_NORTH: f64 = 48.0;

/// How somebody wants the times worked out; None = as the country does.
#[derive(Debug, Clone, Default)]
pub struct Wish {
    pub method: Option<String>,
    pub night: Option<NightRule>,
}

/// The moments of a day, in seconds since 1970.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DayTimes {
    pub sehri: i64,
    pub fajr: i64,
    pub iftar: i64,
    /// from the official table
    pub official: bool,
    /// the rule that stood in for a first light that does not come, or came too early for it
    pub night: Option<NightRule>,
}

pub struct FastPlace<'snapshot> {
    pub row: &'snapshot place::Model,
    pub zone: Zone,
    method: Option<&'snapshot time_method::Model>,
    night: NightRule,
    /// its country publishes a table for it
    pub has_table: bool,
}

pub fn country<'snapshot>(index: &CatalogIndex<'snapshot>, code: &str) -> Option<&'snapshot country::Model> {
    index.snapshot.countries.iter().find(|item| item.code == code)
}

/// The lunar months a country goes by.
#[derive(Debug, Clone, Copy)]
pub struct Moon<'code> {
    pub country: &'code str,
    /// false = another country's: its confirmed dates are only expected here
    pub is_own: bool,
}

pub fn moon<'code>(index: &CatalogIndex<'code>, code: &'code str) -> Moon<'code> {
    let followed = country(index, code).map(|item| item.moon.as_str()).filter(|moon| !moon.is_empty()).unwrap_or(code);
    Moon { country: followed, is_own: followed == code }
}

/// The methods a person may choose from in a country. A country with a method of its own offers no other.
pub fn offered<'snapshot>(index: &CatalogIndex<'snapshot>, code: &str) -> Vec<&'snapshot time_method::Model> {
    let methods = &index.snapshot.time_methods;
    let usual = country(index, code).and_then(|item| item.time_method.as_deref());
    if let Some(own) = methods.iter().find(|item| Some(item.slug.as_str()) == usual && item.only_in.is_some()) {
        return vec![own];
    }
    methods.iter().filter(|item| item.only_in.as_deref().is_none_or(|only| only == code)).collect()
}

#[allow(clippy::cast_possible_truncation)]
fn whole_minute(minutes: f64) -> i64 {
    minutes as i64 * 60
}

impl<'snapshot> FastPlace<'snapshot> {
    /// None when the place's clock is not known: then no time may be told.
    pub fn new(index: &CatalogIndex<'snapshot>, row: &'snapshot place::Model, wish: &Wish) -> Option<Self> {
        let zone = Zone::named(&row.timezone)?;
        let usual = country(index, &row.country_code).and_then(|item| item.time_method.as_deref());
        let offered = offered(index, &row.country_code);
        let find = |slug: Option<&str>| offered.iter().copied().find(|item| Some(item.slug.as_str()) == slug);
        let method = find(wish.method.as_deref()).or_else(|| find(usual));
        let has_table = index.snapshot.districts.iter().any(|item| item.code == row.code);
        Some(Self { row, zone, method, night: wish.night.unwrap_or(NightRule::Middle), has_table })
    }

    fn is_far_north(&self) -> bool {
        self.row.latitude.abs() >= FAR_NORTH
    }

    /// Sunrise, sunset and the like around the noon of a day on this place's own calendar, in minutes since 1970.
    fn event(&self, event: SunEvent, day: i64) -> Option<f64> {
        let spot = Spot { latitude: self.row.latitude, longitude: self.row.longitude };
        #[allow(clippy::cast_precision_loss)]
        let ahead = self.zone.offset((day * DAY_MINUTES + DAY_MINUTES / 2) * 60) as f64 - 4.0 * spot.longitude;
        // where the clock is most of a day off the sun (Tonga, Samoa), the noon of a date belongs to its neighbour in UTC
        #[allow(clippy::cast_possible_truncation, clippy::cast_precision_loss)]
        let solar = day - (ahead / DAY_MINUTES as f64).round() as i64;
        #[allow(clippy::cast_precision_loss)]
        let midnight = (solar * DAY_MINUTES) as f64;
        minutes_utc(event, solar, spot).map(|minutes| midnight + minutes)
    }

    /// First light, and the rule that made it when the sun did not.
    fn dawn(&self, angle: f64, day: i64) -> Option<(f64, Option<NightRule>)> {
        let by_sun = self.event(SunEvent::FirstLight(angle), day);
        let is_bound = self.night == NightRule::Seventh && self.is_far_north();
        if let (Some(light), false) = (by_sun, is_bound) {
            return Some((light, None));
        }
        let (sunset, sunrise) = (self.event(SunEvent::Sunset, day - 1)?, self.event(SunEvent::Sunrise, day)?);
        let share = if self.night == NightRule::Seventh { 7.0 } else { 2.0 };
        let by_rule = sunrise - (sunrise - sunset) / share;
        match by_sun {
            Some(light) if light >= by_rule => Some((light, None)),
            _ => Some((by_rule, Some(self.night))),
        }
    }

    /// The day worked out from the sun. None where the sun does not set or does not rise.
    pub fn calculated(&self, day: &str) -> Option<DayTimes> {
        let (method, date) = (self.method?, day_count(day)?);
        let (dawn, night) = self.dawn(method.fajr_angle, date)?;
        let sunset = self.event(SunEvent::Sunset, date)?;
        Some(DayTimes {
            sehri: whole_minute((dawn - f64::from(method.sehri_care)).floor()),
            fajr: whole_minute((dawn + f64::from(method.fajr_care)).ceil()),
            iftar: whole_minute((sunset + f64::from(method.iftar_care)).ceil()),
            official: false,
            night,
        })
    }

    /// The day as the official table has it.
    pub fn published(&self, row: &fast_time::Model) -> Option<DayTimes> {
        let at = |time: &str| self.zone.unix(&row.day, time);
        Some(DayTimes { sehri: at(&row.sehri_ends)?, fajr: at(&row.fajr)?, iftar: at(&row.iftar)?, official: true, night: None })
    }

    /// The official times of a day, or else those worked out.
    pub fn times(&self, day: &str, table: &Table) -> Option<DayTimes> {
        table.get(day).and_then(|row| self.published(row)).or_else(|| self.calculated(day))
    }

    /// The times of a day of Ramadan: where a table is due, nothing else may stand in for it.
    pub fn season_times(&self, day: &str, table: &Table) -> Option<DayTimes> {
        if self.has_table { table.get(day).and_then(|row| self.published(row)) } else { self.calculated(day) }
    }

    pub fn times_dto(&self, times: &DayTimes) -> DayTimesDto {
        let (sehri, iftar) = (self.zone.wall(times.sehri), self.zone.wall(times.iftar));
        DayTimesDto {
            sehri_ends: sehri.time,
            fajr: self.zone.wall(times.fajr).time,
            iftar: iftar.time,
            sehri_at: sehri.at,
            iftar_at: iftar.at,
            official: times.official,
            night: times.night,
        }
    }

    pub fn method(&self, index: &CatalogIndex<'_>) -> Option<TimeMethodDto> {
        self.method.map(|item| method_dto(index, item))
    }

    /// The rule for nights that never get dark, where that can happen.
    pub fn night(&self) -> Option<NightRule> {
        (self.is_far_north() && !self.has_table).then_some(self.night)
    }

    pub fn dto(&self, index: &CatalogIndex<'_>) -> PlaceDto {
        PlaceDto {
            code: self.row.code.clone(),
            name: index.text(&self.row.name),
            region: self.row.region.clone(),
            country: country(index, &self.row.country_code).map(|item| index.text(&item.name)).unwrap_or_default(),
            country_code: self.row.country_code.clone(),
            timezone: self.row.timezone.clone(),
            has_table: self.has_table,
        }
    }
}

pub fn method_dto(index: &CatalogIndex<'_>, item: &time_method::Model) -> TimeMethodDto {
    TimeMethodDto { slug: item.slug.clone(), name: index.text(&item.name), fajr_angle: item.fajr_angle, sehri_care: item.sehri_care, fajr_care: item.fajr_care, iftar_care: item.iftar_care }
}

/// A place in a list: "Toronto", "Ontario, Canada".
pub fn hint(index: &CatalogIndex<'_>, row: &place::Model) -> String {
    let land = country(index, &row.country_code).map(|item| index.text(&item.name));
    row.region.clone().into_iter().chain(land).collect::<Vec<_>>().join(", ")
}
