//! Lunar months of a country. A month begins when its moon is seen, so every first day is a row that is expected until it is
//! confirmed; correcting one keeps its neighbours 29 or 30 days long.
use crate::app::enums::SeasonStatus;
use crate::app::exceptions::AppError;
use crate::app::models::{fast_season, hijri_month};
use crate::app::services::fast_times::check_first_day;
use crate::app::support::clock::{add_days, days_between};

const SHORTEST: i64 = 29;
const LONGEST: i64 = 30;
pub const RAMADAN: i16 = 9;

/// A day in the lunar calendar.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct LunarDay {
    pub year: i16,
    pub month: i16,
    pub day: i16,
    /// false = the month's first day still depends on the moon
    pub confirmed: bool,
}

/// The lunar date of a day. None beyond the months that are known. `months` are one country's, in order.
pub fn lunar_day(months: &[&hijri_month::Model], day: &str) -> Option<LunarDay> {
    let at = months.partition_point(|month| month.first_day.as_str() <= day).checked_sub(1)?;
    let month = months[at];
    let passed = days_between(&month.first_day, day)?;
    if passed >= LONGEST {
        return None;
    }
    Some(LunarDay { year: month.year, month: month.month, day: i16::try_from(passed).ok()? + 1, confirmed: month.status == SeasonStatus::Confirmed })
}

fn refuse(neighbour: &hijri_month::Model, length: i64) -> AppError {
    AppError::field("first_day", &format!("a month would have {length} days: month {} of {} is already confirmed", neighbour.month, neighbour.year))
}

/// The real first day of a month. Expected neighbours that would become shorter than 29 or longer than 30 days move along; a
/// confirmed one never moves, so the date is refused then. Returns the months to save.
pub fn correct(months: &[&hijri_month::Model], id: i32, first_day: &str, status: SeasonStatus) -> Result<Vec<hijri_month::Model>, AppError> {
    let at = months.iter().position(|month| month.id == id).ok_or(AppError::NotFound("month"))?;
    check_first_day(&months[at].first_day, first_day)?;
    let moved = hijri_month::Model { first_day: first_day.to_owned(), status, ..months[at].clone() };
    let mut changed = vec![moved.clone()];
    let mut follow = |neighbours: &mut dyn Iterator<Item = &&hijri_month::Model>, direction: i64| -> Result<(), AppError> {
        let mut beside = moved.first_day.clone();
        for month in neighbours {
            let length = days_between(&beside, &month.first_day).unwrap_or(0) * direction;
            if (SHORTEST..=LONGEST).contains(&length) {
                break;
            }
            if month.status == SeasonStatus::Confirmed {
                return Err(refuse(month, length));
            }
            beside = add_days(&beside, length.clamp(SHORTEST, LONGEST) * direction).unwrap_or(beside);
            changed.push(hijri_month::Model { first_day: beside.clone(), ..(*month).clone() });
        }
        Ok(())
    };
    follow(&mut months[at + 1..].iter(), 1)?;
    follow(&mut months[..at].iter().rev(), -1)?;
    Ok(changed)
}

/// Ramadan's seasons as the corrected months have them: the first day, and 29 days once Shawwal is confirmed so early.
pub fn seasons_after(changed: &[hijri_month::Model], months: &[&hijri_month::Model], seasons: &[fast_season::Model]) -> Vec<fast_season::Model> {
    let find = |country: &str, year: i16, number: i16| {
        let is = |month: &hijri_month::Model| month.country_code == country && month.year == year && month.month == number;
        changed.iter().find(|month| is(month)).or_else(|| months.iter().copied().find(|month| is(month)))
    };
    seasons
        .iter()
        .filter_map(|season| {
            let ramadan = find(&season.country_code, season.hijri_year, RAMADAN)?;
            let end = find(&season.country_code, season.hijri_year, RAMADAN + 1).filter(|month| month.status == SeasonStatus::Confirmed);
            let length = end.and_then(|month| days_between(&ramadan.first_day, &month.first_day)).unwrap_or(LONGEST);
            let fresh = fast_season::Model { first_day: ramadan.first_day.clone(), status: ramadan.status, days: i16::try_from(length).unwrap_or(season.days), ..season.clone() };
            (&fresh != season).then_some(fresh)
        })
        .collect()
}
