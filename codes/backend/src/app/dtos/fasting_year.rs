//! Fasting all year over HTTP: the calendar with lunar dates and times, a person's own choice, and the admin's side.
use crate::app::dtos::catalog::SourceDto;
use crate::app::dtos::fasting::PlaceDto;
use crate::app::dtos::mode::FastingReasonDto;
use crate::app::enums::{FastKind, FastStance, Madhab, NightRule, SeasonStatus};
use crate::app::support::i18n::LocalizedText;
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Serialize, Clone, Copy, PartialEq, Eq, TS)]
#[ts(export)]
pub struct LunarDateDto {
    pub year: i16,
    /// 1 = Muharram
    pub month: i16,
    pub day: i16,
    /// false = expected; it can move by a day with the moon
    pub confirmed: bool,
}

/// The times of one day in one place.
#[derive(Debug, Serialize, Clone, PartialEq, Eq, TS)]
#[ts(export)]
pub struct DayTimesDto {
    /// "HH:MM", 24-hour, local time
    pub sehri_ends: String,
    pub fajr: String,
    pub iftar: String,
    /// the same moments with their offset, to count down on a device in any time zone
    pub sehri_at: String,
    pub iftar_at: String,
    /// true = from the official table; false = worked out from the sun, with minutes of care
    pub official: bool,
    /// the rule that stood in for a first light that never comes that night
    pub night: Option<NightRule>,
}

#[derive(Debug, Serialize, Clone, PartialEq, Eq, TS)]
#[ts(export)]
pub struct CalendarDayDto {
    /// ISO date
    pub day: String,
    /// None beyond the lunar months that are known
    pub lunar: Option<LunarDateDto>,
    /// None without a place, and where the sun does not set or rise that day
    pub times: Option<DayTimesDto>,
    /// slugs of the fasts of this day, the most particular first; on a forbidden day only what forbids it
    pub fasts: Vec<String>,
}

/// A kind of fast (or of day without one).
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastDto {
    pub slug: String,
    pub kind: FastKind,
    pub stance: FastStance,
    pub name: String,
    pub reason: String,
    /// any so many of its days; None = each of them
    pub pick: Option<i16>,
    pub source: Option<SourceDto>,
    /// what the chosen school of law says, once a scholar has read it
    pub note: Option<String>,
    /// when it comes round next: first and last day of that stretch
    pub next_day: Option<String>,
    pub next_last: Option<String>,
}

/// How times are worked out where no official table exists.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TimeMethodDto {
    pub slug: String,
    pub name: String,
    pub fajr_angle: f64,
    pub sehri_care: i16,
    pub fajr_care: i16,
    pub iftar_care: i16,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastCalendarDto {
    pub today: String,
    pub place: Option<PlaceDto>,
    pub days: Vec<CalendarDayDto>,
    pub fasts: Vec<FastDto>,
    /// the next day of a fast in `keep` (or of Ramadan) whose iftar is still ahead
    pub next: Option<CalendarDayDto>,
    pub method: Option<TimeMethodDto>,
    /// what else the person may choose; one entry = nothing to choose
    pub methods: Vec<TimeMethodDto>,
    /// the rule in use for nights that never get dark; None where that cannot happen
    pub night: Option<NightRule>,
}

#[derive(Debug, Deserialize)]
pub struct FastCalendarQuery {
    pub place: Option<String>,
    /// slug of a method; the country's own when absent
    pub method: Option<String>,
    pub night: Option<NightRule>,
    pub madhab: Option<Madhab>,
    /// ISO date; today when absent
    pub from: Option<String>,
    pub days: Option<i64>,
    /// slugs of the voluntary fasts the person keeps, with commas between
    pub keep: Option<String>,
    pub lang: Option<String>,
}

/// Where a person fasts, their school of law and the voluntary fasts they keep.
#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct FastingChoiceInputDto {
    pub place: Option<String>,
    /// slug of a method; None = as the country does
    pub method: Option<String>,
    pub night: Option<NightRule>,
    pub madhab: Option<Madhab>,
    pub fasts: Vec<String>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastingChoiceDto {
    pub place: Option<String>,
    /// slug of a method; None = as the country does
    pub method: Option<String>,
    pub night: Option<NightRule>,
    pub madhab: Option<Madhab>,
    pub fasts: Vec<String>,
    /// why this person should see a doctor before fasting (empty = no reason known)
    pub doctor_first: Vec<FastingReasonDto>,
}

/// Admin: a way to work times out.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct TimeMethodAdminDto {
    pub slug: String,
    #[serde(flatten)]
    pub fields: TimeMethodInputDto,
    /// offered only in this country
    pub only_in: Option<String>,
    /// how many countries go by it
    pub countries: u32,
}

#[derive(Debug, Serialize, Deserialize, TS)]
#[ts(export)]
pub struct TimeMethodInputDto {
    pub name: LocalizedText,
    /// degrees of the sun below the horizon at first light
    pub fajr_angle: f64,
    /// minutes of care: suhoor ends so much earlier, Fajr and iftar come so much later
    pub sehri_care: i16,
    pub fajr_care: i16,
    pub iftar_care: i16,
}

/// Admin: how a country keeps its fasts.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct CountryTimesDto {
    pub code: String,
    pub name: LocalizedText,
    #[serde(flatten)]
    pub fields: CountryTimesInputDto,
}

#[derive(Debug, Serialize, Deserialize, TS)]
#[ts(export)]
pub struct CountryTimesInputDto {
    /// slug of a method
    pub method: Option<String>,
    /// whose lunar months it follows: a country code
    pub moon: String,
}

/// Admin: a lunar month.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct HijriMonthDto {
    pub id: i32,
    pub country: String,
    pub year: i16,
    pub month: i16,
    pub first_day: String,
    pub status: SeasonStatus,
}

/// Admin: what a school of law says about a fast. It is shown only with the name of the scholar who read it.
#[derive(Debug, Serialize, Deserialize, TS)]
#[ts(export)]
pub struct FastNoteAdminDto {
    pub madhab: Madhab,
    pub note: LocalizedText,
    pub active: bool,
    pub reviewed_by: Option<String>,
}

/// Admin: a kind of fast, both languages.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastDayAdminDto {
    pub slug: String,
    #[serde(flatten)]
    pub fields: FastDayInputDto,
    pub source: Option<SourceDto>,
    pub notes: Vec<FastNoteAdminDto>,
}

#[derive(Debug, Serialize, Deserialize, Clone, TS)]
#[ts(export)]
pub struct FastDayInputDto {
    pub kind: FastKind,
    /// weekly: 0 = Sunday
    pub weekday: Option<i16>,
    /// lunar: None = every month
    pub month: Option<i16>,
    pub first: Option<i16>,
    pub last: Option<i16>,
    pub pick: Option<i16>,
    pub stance: FastStance,
    pub name: LocalizedText,
    pub reason: LocalizedText,
    /// a key of `sources`
    pub source_key: Option<String>,
    pub active: bool,
    pub sort: i32,
}
