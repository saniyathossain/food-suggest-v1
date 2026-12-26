//! Clocks of the world: summer time cannot be guessed, so it comes from the time-zone table built into the program.
use crate::app::support::clock::{civil_from_days, day_count};
use jiff::tz::TimeZone;
use jiff::Timestamp;

const DAY: i64 = 86_400;
const MINUTE: i64 = 60;

#[derive(Debug, Clone)]
pub struct Zone(TimeZone);

/// A moment as the clock on the wall shows it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Wall {
    /// ISO date
    pub day: String,
    /// "HH:MM", 24-hour
    pub time: String,
    /// the whole moment with its offset: "2027-02-09T05:18:00+06:00"
    pub at: String,
    pub minute: u16,
}

impl Zone {
    /// Bangladesh: UTC+6 all year. The clock of whoever has chosen no place.
    pub fn dhaka() -> Self {
        Self(TimeZone::fixed(jiff::tz::offset(6)))
    }

    /// None for a name the table does not know.
    pub fn named(name: &str) -> Option<Self> {
        TimeZone::get(name).ok().map(Self)
    }

    /// Minutes this clock is ahead of UTC at a moment.
    pub fn offset(&self, unix: i64) -> i64 {
        let Ok(moment) = Timestamp::from_second(unix) else { return 0 };
        i64::from(self.0.to_offset(moment).seconds()) / MINUTE
    }

    pub fn wall(&self, unix: i64) -> Wall {
        let offset = self.offset(unix);
        let local = unix + offset * MINUTE;
        let minute = local.rem_euclid(DAY) / MINUTE;
        let day = civil_from_days(local.div_euclid(DAY));
        let time = format!("{:02}:{:02}", minute / 60, minute % 60);
        let sign = if offset < 0 { '-' } else { '+' };
        let at = format!("{day}T{time}:00{sign}{:02}:{:02}", offset.abs() / 60, offset.abs() % 60);
        Wall { day, time, at, minute: u16::try_from(minute).unwrap_or(0) }
    }

    /// The moment this clock shows a time ("HH:MM") on a day. None when either is malformed.
    pub fn unix(&self, day: &str, time: &str) -> Option<i64> {
        let (hour, minute) = time.split_once(':')?;
        let shown = day_count(day)? * DAY + (hour.parse::<i64>().ok()? * 60 + minute.parse::<i64>().ok()?) * MINUTE;
        // near a change of the clock the first guess may take the wrong side of it
        let guess = shown - self.offset(shown) * MINUTE;
        Some(shown - self.offset(guess) * MINUTE)
    }
}

#[cfg(test)]
mod tests {
    use super::Zone;

    #[test]
    fn summer_time_is_known() {
        let london = Zone::named("Europe/London").expect("zone");
        // the clocks go forward on 28 March 2027 at 01:00 UTC
        let before = london.unix("2027-03-27", "18:20").expect("moment");
        let after = london.unix("2027-03-28", "19:22").expect("moment");
        assert_eq!((london.wall(before).at.as_str(), london.wall(after).at.as_str()), ("2027-03-27T18:20:00+00:00", "2027-03-28T19:22:00+01:00"));
        assert_eq!((after - before) / 60, 24 * 60 + 2);
        let sydney = Zone::named("Australia/Sydney").expect("zone");
        assert_eq!((sydney.offset(before), sydney.offset(before + 30 * 86_400)), (660, 600));
        let new_york = Zone::named("America/New_York").expect("zone");
        assert_eq!(new_york.wall(0).at, "1969-12-31T19:00:00-05:00");
        assert!(Zone::named("Nowhere/Town").is_none());
    }
}
