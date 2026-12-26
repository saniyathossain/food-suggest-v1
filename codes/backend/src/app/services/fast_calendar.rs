//! Fasting all year: which fasts fall on a day, and that day's sehri and iftar. The official table always wins; a day without one is
//! worked out from the sun, with minutes of care, and says so. Without a place there is no time, and beyond the known lunar months
//! there is no fast either, since a Monday there might be Eid.
use crate::app::dtos::fasting_year::{CalendarDayDto, FastDto, LunarDateDto, TimeMethodDto};
use crate::app::enums::{FastKind, FastStance, Madhab};
use crate::app::models::{fast_day, hijri_month};
use crate::app::services::fast_place::{country, method_dto, moon, FastPlace, Table};
use crate::app::services::fast_times::Now;
use crate::app::services::hijri::{lunar_day, LunarDay};
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{add_days, weekday};

/// Far enough to meet every yearly fast once: a lunar year and a little.
pub const DAYS_AHEAD: i64 = 400;

pub struct Calendar<'snapshot> {
    index: &'snapshot CatalogIndex<'snapshot>,
    months: Vec<&'snapshot hijri_month::Model>,
    /// the moon has been looked for in the country itself
    is_own_moon: bool,
    country: &'snapshot str,
    place: Option<&'snapshot FastPlace<'snapshot>>,
}

pub fn months_of<'snapshot>(months: &'snapshot [hijri_month::Model], country: &str) -> Vec<&'snapshot hijri_month::Model> {
    let mut found: Vec<_> = months.iter().filter(|month| month.country_code == country).collect();
    found.sort_by(|left, right| left.first_day.cmp(&right.first_day));
    found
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
    /// Without a place the calendar is that of `home`, and has no times.
    pub fn new(index: &'snapshot CatalogIndex<'snapshot>, home: &'snapshot str, place: Option<&'snapshot FastPlace<'snapshot>>) -> Self {
        let country = place.map_or(home, |item| item.row.country_code.as_str());
        let moon = moon(index, country);
        Self { index, months: months_of(&index.snapshot.hijri_months, moon.country), is_own_moon: moon.is_own, country, place }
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

    pub fn day(&self, day: &str, table: &Table) -> CalendarDayDto {
        let lunar = lunar_day(&self.months, day).map(|found| LunarDateDto { year: found.year, month: found.month, day: found.day, confirmed: found.confirmed && self.is_own_moon });
        let times = self.place.and_then(|item| item.times(day, table).map(|times| item.times_dto(&times)));
        CalendarDayDto { day: day.to_owned(), lunar, times, fasts: self.fasts_on(day).iter().map(|fast| fast.slug.clone()).collect() }
    }

    /// The next days that somebody who keeps these voluntary fasts will fast. With a place they begin yesterday, since far north an iftar
    /// can come after midnight, and there are three, since two may be over. A fast on any few of its days (six of Shawwal) has no day
    /// of its own.
    pub fn kept_days(&self, today: &str, keep: &[&str]) -> Vec<String> {
        let is_kept = |fast: &&fast_day::Model| fast.stance == FastStance::Obligatory || (fast.stance == FastStance::Sunnah && fast.pick.is_none() && keep.contains(&fast.slug.as_str()));
        (-i64::from(self.place.is_some())..DAYS_AHEAD).filter_map(|offset| add_days(today, offset)).filter(|day| self.fasts_on(day).iter().any(is_kept)).take(3).collect()
    }

    /// The first of these days whose iftar is still ahead (without a place: the first).
    pub fn next(&self, kept: &[String], table: &Table, now: &Now) -> Option<CalendarDayDto> {
        let is_ahead = |day: &&String| match self.place.and_then(|item| item.times(day, table)) {
            Some(times) => times.iftar > now.unix,
            None => day.as_str() >= now.today.as_str(),
        };
        kept.iter().find(is_ahead).map(|day| self.day(day, table))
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
        if let Some(place) = self.place {
            return place.method(self.index);
        }
        let slug = country(self.index, self.country)?.time_method.as_deref()?;
        self.index.snapshot.time_methods.iter().find(|item| item.slug == slug).map(|item| method_dto(self.index, item))
    }
}
