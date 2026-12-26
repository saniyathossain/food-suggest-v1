//! Where the sun is, by NOAA's solar equations: good to a fraction of a minute between the polar circles. It works out times for days
//! without an official table, and checks a table before it is saved.

/// The upper rim of the sun gone, with the air's bending.
const SUNSET_ANGLE: f64 = 0.833;
const DAY_MINUTES: f64 = 1440.0;
/// 1970-01-01 as a Julian day
const UNIX_EPOCH: f64 = 2_440_587.5;
const J2000: f64 = 2_451_545.0;
const DAYS_PER_CENTURY: f64 = 36_525.0;
/// The sun moves during the day, so the time is worked out again for the time found.
const PASSES: usize = 4;

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum SunEvent {
    /// first light (sehri ends, Fajr begins): the sun this many degrees below the horizon
    FirstLight(f64),
    Sunrise,
    Sunset,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Spot {
    pub latitude: f64,
    pub longitude: f64,
}

/// The sun at a moment: its declination in radians, and how many minutes the sundial is ahead of the clock.
struct Sun {
    declination: f64,
    equation: f64,
}

fn sun_at(julian_day: f64) -> Sun {
    let century = (julian_day - J2000) / DAYS_PER_CENTURY;
    let longitude = (280.46646 + century * (36_000.769_83 + century * 0.000_303_2)).rem_euclid(360.0);
    let anomaly = (357.52911 + century * (35_999.050_29 - 0.000_153_7 * century)).to_radians();
    let eccentricity = 0.016_708_634 - century * (0.000_042_037 + 0.000_000_126_7 * century);
    let center = anomaly.sin() * (1.914_602 - century * (0.004_817 + 0.000_014 * century)) + (2.0 * anomaly).sin() * (0.019_993 - 0.000_101 * century) + (3.0 * anomaly).sin() * 0.000_289;
    let node = (125.04 - 1934.136 * century).to_radians();
    let apparent = (longitude + center - 0.005_69 - 0.004_78 * node.sin()).to_radians();
    let mean_tilt = 23.0 + (26.0 + (21.448 - century * (46.815 + century * (0.000_59 - century * 0.001_813))) / 60.0) / 60.0;
    let tilt = (mean_tilt + 0.002_56 * node.cos()).to_radians();
    let half_tilt = (tilt / 2.0).tan().powi(2);
    let mean = longitude.to_radians();
    let equation = half_tilt * (2.0 * mean).sin() - 2.0 * eccentricity * anomaly.sin() + 4.0 * eccentricity * half_tilt * anomaly.sin() * (2.0 * mean).cos()
        - 0.5 * half_tilt * half_tilt * (4.0 * mean).sin()
        - 1.25 * eccentricity * eccentricity * (2.0 * anomaly).sin();
    Sun { declination: (tilt.sin() * apparent.sin()).asin(), equation: 4.0 * equation.to_degrees() }
}

/// Minutes from midnight UTC of a day (counted from 1970-01-01) to a sun event around that day's noon at the spot. Far from Greenwich it
/// can be below 0 or beyond a whole day. None where the sun never gets there that day.
pub fn minutes_utc(event: SunEvent, day: i64, spot: Spot) -> Option<f64> {
    let (angle, side) = match event {
        SunEvent::FirstLight(angle) => (angle, 1.0),
        SunEvent::Sunrise => (SUNSET_ANGLE, 1.0),
        SunEvent::Sunset => (SUNSET_ANGLE, -1.0),
    };
    #[allow(clippy::cast_precision_loss)]
    let midnight = day as f64 + UNIX_EPOCH;
    let place = spot.latitude.to_radians();
    let mut minutes = 720.0 - 360.0 * side - 4.0 * spot.longitude;
    for _ in 0..PASSES {
        let sun = sun_at(midnight + minutes / DAY_MINUTES);
        let cos_hour = ((-angle).to_radians().sin() - place.sin() * sun.declination.sin()) / (place.cos() * sun.declination.cos());
        if !(-1.0..=1.0).contains(&cos_hour) {
            return None;
        }
        minutes = 720.0 - 4.0 * (spot.longitude + side * cos_hour.acos().to_degrees()) - sun.equation;
    }
    Some(minutes)
}

/// The same on a clock this many minutes ahead of UTC, as minutes after its midnight.
pub fn minute_of(event: SunEvent, day: i64, spot: Spot, offset_minutes: f64) -> Option<f64> {
    minutes_utc(event, day, spot).map(|minutes| (minutes + offset_minutes).rem_euclid(DAY_MINUTES))
}

#[cfg(test)]
mod tests {
    use super::{minute_of, Spot, SunEvent};
    use crate::app::support::clock::day_count;

    const DHAKA: Spot = Spot { latitude: 23.81, longitude: 90.41 };
    const DHAKA_OFFSET: f64 = 360.0;

    fn close(found: Option<f64>, hour: f64, minute: f64) {
        let found = found.expect("the sun gets there");
        assert!((found - (hour * 60.0 + minute)).abs() < 4.0, "{found} is not near {hour}:{minute}");
    }

    #[test]
    fn dhaka_in_february_matches_the_published_table() {
        // the Islamic Foundation prints sehri 05:18 and iftar 17:52 for Dhaka on 9 February 2027, with its own minutes of care
        let day = day_count("2027-02-09").expect("day");
        close(minute_of(SunEvent::FirstLight(18.0), day, DHAKA, DHAKA_OFFSET), 5.0, 18.0);
        close(minute_of(SunEvent::Sunset, day, DHAKA, DHAKA_OFFSET), 17.0, 52.0);
    }

    #[test]
    fn a_polar_summer_has_no_sunset_and_a_far_northern_june_no_dawn() {
        let june = day_count("2027-06-21").expect("day");
        assert!(minute_of(SunEvent::Sunset, june, Spot { latitude: 80.0, longitude: 20.0 }, 0.0).is_none());
        assert!(minute_of(SunEvent::FirstLight(18.0), june, Spot { latitude: 59.91, longitude: 10.75 }, 120.0).is_none());
    }
}
