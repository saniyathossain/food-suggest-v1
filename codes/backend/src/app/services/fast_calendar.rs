//! Fasting all year: which fasts fall on a day, and that day's sehri and iftar. The official table always wins; a day without one is
//! worked out from the sun, with minutes of care, and says so. Without a place there is no time, and beyond the known lunar months
//! there is no fast either, since a Monday there might be Eid.
use crate::app::dtos::fasting_year::{CalendarDayDto, DayTimesDto, FastDto, LunarDateDto, TimeMethodDto};
use crate::app::enums::{FastKind, FastStance, Madhab};
use crate::app::models::{district, fast_day, fast_time, hijri_month, time_method};
use crate::app::services::fast_times::{moment, Now};
use crate::app::services::hijri::{lunar_day, LunarDay};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{add_days, day_count, weekday, DHAKA_OFFSET_MINUTES};
use crate::app::support::sun::{minute_of, Spot, SunEvent};
use std::collections::HashMap;

/// Far enough to meet every yearly fast once: a lunar year and a little.
pub const DAYS_AHEAD: i64 = 400;

pub struct Calendar<'snapshot> {
    index: &'snapshot CatalogIndex<'snapshot>,
    months: Vec<&'snapshot hijri_month::Model>,
    method: Option<&'snapshot time_method::Model>,
    place: Option<&'snapshot district::Model>,
}

pub fn months_of<'snapshot>(months: &'snapshot [hijri_month::Model], country: &str) -> Vec<&'snapshot hijri_month::Model> {
    let mut found: Vec<_> = months.iter().filter(|month| month.country_code == country).collect();
    found.sort_by(|left, right| left.first_day.cmp(&right.first_day));
    found
}

fn clock(minutes: f64) -> String {
    #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
    let minutes = minutes.rem_euclid(1440.0) as u16;
    format!("{:02}:{:02}", minutes / 60, minutes % 60)
}

/// A day's times from the sun: sehri ends early and iftar comes late by the method's care, both rounded to the careful side.
pub fn calculated(method: &time_method::Model, spot: Spot, day: &str) -> Option<DayTimesDto> {
    let date = day_count(day)?;
    let dawn = minute_of(SunEvent::FirstLight(method.fajr_angle), date, spot, DHAKA_OFFSET_MINUTES)?;
    let sunset = minute_of(SunEvent::Sunset, date, spot, DHAKA_OFFSET_MINUTES)?;
    let sehri_ends = clock((dawn - f64::from(method.sehri_care)).floor());
    let iftar = clock((sunset + f64::from(method.iftar_care)).ceil());
    Some(DayTimesDto { sehri_at: moment(day, &sehri_ends), iftar_at: moment(day, &iftar), fajr: clock((dawn + f64::from(method.fajr_care)).ceil()), sehri_ends, iftar, official: false })
}

fn falls_on(fast: &fast_day::Model, weekday: Option<i16>, lunar: LunarDay) -> bool {
    match fast.kind {
        FastKind::Weekly => fast.weekday == weekday,
        FastKind::Lunar => {
            let within = fast.first.is_some_and(|first| first <= lunar.day) && fast.last.is_some_and(|last| lunar.day <= last);
            within && fast.month.is_none_or(|month| month == lunar.month)
        }
    }
}

impl<'snapshot> Calendar<'snapshot> {
    pub fn new(index: &'snapshot CatalogIndex<'snapshot>, country: &str, place: Option<&'snapshot district::Model>) -> Self {
        let slug = index.snapshot.countries.iter().find(|item| item.code == country).and_then(|item| item.time_method.as_deref());
        let method = index.snapshot.time_methods.iter().find(|item| Some(item.slug.as_str()) == slug);
        Self { index, months: months_of(&index.snapshot.hijri_months, country), method, place }
    }

    /// The fasts of a day. What forbids fasting leaves nothing else standing, and in Ramadan there is only Ramadan.
    pub fn fasts_on(&self, day: &str) -> Vec<&'snapshot fast_day::Model> {
        let Some(lunar) = lunar_day(&self.months, day) else { return Vec::new() };
        let weekday = weekday(day);
        let found: Vec<_> = self.index.snapshot.fast_days.iter().filter(|fast| fast.active && falls_on(fast, weekday, lunar)).collect();
        for alone in [FastStance::Forbidden, FastStance::Obligatory] {
            if found.iter().any(|fast| fast.stance == alone) {
                return found.into_iter().filter(|fast| fast.stance == alone).collect();
            }
        }
        found
    }

    fn times(&self, day: &str, official: &HashMap<String, fast_time::Model>) -> Option<DayTimesDto> {
        let place = self.place?;
        if let Some(row) = official.get(day) {
            let (sehri_at, iftar_at) = (moment(day, &row.sehri_ends), moment(day, &row.iftar));
            return Some(DayTimesDto { sehri_ends: row.sehri_ends.clone(), fajr: row.fajr.clone(), iftar: row.iftar.clone(), sehri_at, iftar_at, official: true });
        }
        calculated(self.method?, Spot { latitude: place.latitude, longitude: place.longitude }, day)
    }

    pub fn day(&self, day: &str, official: &HashMap<String, fast_time::Model>) -> CalendarDayDto {
        let lunar = lunar_day(&self.months, day).map(|found| LunarDateDto { year: found.year, month: found.month, day: found.day, confirmed: found.confirmed });
        CalendarDayDto { day: day.to_owned(), lunar, times: self.times(day, official), fasts: self.fasts_on(day).iter().map(|fast| fast.slug.clone()).collect() }
    }

    /// The next days, from today, that somebody who keeps these voluntary fasts will fast. Two, since today's may be over. A fast on
    /// any few of its days (six of Shawwal) has no day of its own.
    pub fn kept_days(&self, today: &str, keep: &[&str]) -> Vec<String> {
        let is_kept = |fast: &&fast_day::Model| fast.stance == FastStance::Obligatory || (fast.stance == FastStance::Sunnah && fast.pick.is_none() && keep.contains(&fast.slug.as_str()));
        (0..DAYS_AHEAD).filter_map(|offset| add_days(today, offset)).filter(|day| self.fasts_on(day).iter().any(is_kept)).take(2).collect()
    }

    /// The first of these days whose iftar is still ahead (without a place: the first).
    pub fn next(&self, kept: &[String], official: &HashMap<String, fast_time::Model>, now: Now<'_>) -> Option<CalendarDayDto> {
        kept.iter().map(|day| self.day(day, official)).find(|found| found.times.as_ref().is_none_or(|times| now.is_before(&found.day, &times.iftar)))
    }

    /// Every active kind of fast, with the next stretch of days it falls on.
    pub fn kinds(&self, today: &str, madhab: Option<Madhab>) -> Vec<FastDto> {
        let ahead: Vec<(String, Vec<&str>)> = (0..DAYS_AHEAD)
            .filter_map(|offset| add_days(today, offset))
            .map(|day| {
                let slugs = self.fasts_on(&day).iter().map(|fast| fast.slug.as_str()).collect();
                (day, slugs)
            })
            .collect();
        self.index.snapshot.fast_days.iter().filter(|fast| fast.active).map(|fast| self.kind(fast, &ahead, madhab)).collect()
    }

    fn kind(&self, fast: &fast_day::Model, ahead: &[(String, Vec<&str>)], madhab: Option<Madhab>) -> FastDto {
        let is_on = |(_, slugs): &&(String, Vec<&str>)| slugs.contains(&fast.slug.as_str());
        let stretch: Vec<&String> = ahead.iter().skip_while(|day| !is_on(day)).take_while(is_on).map(|(day, _)| day).collect();
        let note = self.index.snapshot.fast_day_notes.iter().find(|row| row.active && row.fast_slug == fast.slug && Some(row.madhab) == madhab);
        FastDto {
            slug: fast.slug.clone(),
            kind: fast.kind,
            stance: fast.stance,
            name: self.index.text(&fast.name),
            reason: self.index.text(&fast.reason),
            pick: fast.pick,
            source: self.index.source(fast.source_id),
            note: note.map(|row| self.index.text(&row.note)),
            next_day: stretch.first().map(|day| (*day).clone()),
            next_last: stretch.last().map(|day| (*day).clone()),
        }
    }

    pub fn method(&self) -> Option<TimeMethodDto> {
        self.method.map(|item| TimeMethodDto {
            slug: item.slug.clone(),
            name: self.index.text(&item.name),
            fajr_angle: item.fajr_angle,
            sehri_care: item.sehri_care,
            fajr_care: item.fajr_care,
            iftar_care: item.iftar_care,
        })
    }
}
