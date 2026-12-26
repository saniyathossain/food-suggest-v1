//! Sehri and iftar times over HTTP: the districts, the fast that is on or comes next, and the admin's side of both.
use crate::app::dtos::catalog::SourceDto;
use crate::app::dtos::ops::ImportIssueDto;
use crate::app::enums::{Division, FastMoment, SeasonStatus};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct DistrictDto {
    pub code: String,
    pub name: String,
    pub division: Division,
}

/// One day of the fast. A time is None when none was published for that day: it is never calculated or guessed.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastDayDto {
    /// 1 = the first fast
    pub number: i32,
    /// ISO date
    pub day: String,
    /// "HH:MM", 24-hour, Bangladesh time
    pub sehri_ends: Option<String>,
    pub fajr: Option<String>,
    pub iftar: Option<String>,
}

/// A sehri or iftar still to come.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastEventDto {
    pub kind: FastMoment,
    pub number: i32,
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
    /// None = no district was asked for, and then there are no times
    pub district: Option<DistrictDto>,
    pub days: Vec<FastDayDto>,
    /// every sehri and iftar still to come, the next one first
    pub upcoming: Vec<FastEventDto>,
    pub source: Option<SourceDto>,
    /// ISO date the times were last loaded
    pub times_on: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct FastingQuery {
    pub district: Option<String>,
    pub lang: Option<String>,
}

/// Admin: a season with what its table still lacks.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastSeasonAdminDto {
    pub id: i32,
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
