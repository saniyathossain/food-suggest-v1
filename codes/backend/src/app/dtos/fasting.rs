//! Sehri and iftar times over HTTP: the places, the fast that is on or comes next, and the admin's side of both.
use crate::app::dtos::catalog::SourceDto;
use crate::app::dtos::ops::ImportIssueDto;
use crate::app::dtos::fasting_year::TimeMethodDto;
use crate::app::enums::{FastMoment, NightRule, SeasonStatus};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct PlaceDto {
    pub code: String,
    pub name: String,
    /// tells two places of one name apart: a state, or the big city nearby
    pub region: Option<String>,
    pub country: String,
    pub country_code: String,
    /// IANA name, such as "Europe/London"
    pub timezone: String,
    /// true = a district of Bangladesh, whose times an official table gives
    pub has_table: bool,
}

/// One day of the fast. A time is None when the official table lacks that day, or where the sun does not
/// set or rise.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastDayDto {
    /// 1 = the first fast
    pub number: i32,
    /// ISO date
    pub day: String,
    /// "HH:MM", 24-hour, local time
    pub sehri_ends: Option<String>,
    pub fajr: Option<String>,
    pub iftar: Option<String>,
    /// the same moments with their offset
    pub sehri_at: Option<String>,
    pub iftar_at: Option<String>,
    /// when the water count of the night before this fast ends: with sehri, or at noon where its time is not known.
    /// Without an offset ("2027-02-09T12:00:00") it is by the device's own clock, as no place was chosen
    pub water_ends: String,
}

/// A sehri or iftar still to come.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastEventDto {
    pub kind: FastMoment,
    pub number: i32,
    /// the day of the fast; far north an iftar can come after midnight, and `at` has the real date
    pub day: String,
    pub time: String,
    /// the same moment with its offset ("2027-02-09T05:18:00+06:00"), to count down on a device in any time zone
    pub at: String,
}

/// The fast that is on or comes next.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastingDto {
    /// the mode's slug and name
    pub mode: String,
    pub name: String,
    pub hijri_year: i16,
    pub first_day: String,
    pub last_day: String,
    /// false = the first day still depends on the moon
    pub confirmed: bool,
    /// today's fast; None before the first one
    pub today: Option<i32>,
    /// None = no place was asked for, and then there are no times
    pub place: Option<PlaceDto>,
    /// how the times were worked out; None = they are from the official table
    pub method: Option<TimeMethodDto>,
    pub days: Vec<FastDayDto>,
    /// every sehri and iftar still to come, the next one first
    pub upcoming: Vec<FastEventDto>,
    pub source: Option<SourceDto>,
    /// ISO date the times were last loaded
    pub times_on: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct FastingQuery {
    pub place: Option<String>,
    /// slug of the method times are worked out by; the country's own when absent
    pub method: Option<String>,
    pub night: Option<NightRule>,
    pub lang: Option<String>,
}

/// Admin: a season with what its table still lacks.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastSeasonAdminDto {
    pub id: i32,
    /// whose moon it follows
    pub country: String,
    pub mode_en: String,
    pub mode_bn: String,
    pub hijri_year: i16,
    pub first_day: String,
    pub last_day: String,
    pub status: SeasonStatus,
    pub source: Option<SourceDto>,
    pub times_on: Option<String>,
    pub districts: u32,
    /// days of the fast that some district has no times for
    pub missing_days: Vec<String>,
}

/// Admin: the first day once the moon is seen.
#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct FastSeasonPatchDto {
    pub first_day: String,
    pub status: SeasonStatus,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct FastTimesImportDto {
    /// CSV: district,day,sehri_ends,fajr,iftar
    pub data: String,
    /// only check and report; change nothing
    #[serde(default)]
    pub dry_run: bool,
}

/// All or nothing: with one problem no time is saved.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastTimesImportResultDto {
    pub rows: u32,
    pub districts: u32,
    pub days: u32,
    pub added: u32,
    pub changed: u32,
    /// how many problems there are; `rejected` names the first hundred
    pub problems: u32,
    pub rejected: Vec<ImportIssueDto>,
    pub saved: bool,
}
