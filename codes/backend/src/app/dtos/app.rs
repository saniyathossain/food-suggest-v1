//! What the phone app sends and reads: its session, the settings it starts with, and its counts.
use crate::app::dtos::account::MeDto;
use crate::app::enums::{AppEventKind, AppGrade, AppPlatform, AppScreen, ClientKind, RootedPolicy};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct AppSignInDto {
    pub email: String,
    pub password: String,
    /// what the person sees in the list of their devices: "iPhone 17"
    #[serde(default)]
    pub device_name: String,
    /// `seal` of an earlier sign-in on this phone: wrong guesses made elsewhere then do not count against it
    #[serde(default)]
    #[ts(optional)]
    pub seal: Option<String>,
}

/// The token is said once and kept by the phone; the server keeps only its hash.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct AppSessionDto {
    pub token: String,
    /// unix seconds
    pub expires_at: i64,
    pub seal: Option<String>,
    pub me: MeDto,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct DeviceDto {
    pub id: i64,
    pub kind: ClientKind,
    /// the phone's name, or the browser and its system: "Chrome · Windows"
    pub name: String,
    /// YYYY-MM-DD; empty = before this was kept
    pub last_seen_on: String,
    pub is_this: bool,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct DeleteAccountDto {
    pub password: String,
}

// ---- settings -------------------------------------------------------------------------------------------------------

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct AppLinksDto {
    pub app_store: Option<String>,
    pub play_store: Option<String>,
    pub privacy: Option<String>,
}

/// Screens of the app that can be switched off without a new version.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct AppFeaturesDto {
    pub fasting_reminders: bool,
    pub graphs: bool,
    pub treat_day: bool,
}

impl Default for AppFeaturesDto {
    fn default() -> Self {
        Self { fasting_reminders: true, graphs: true, treat_day: true }
    }
}

/// How website and app count what they do.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct AppCountingDto {
    pub is_on: bool,
    /// screens too, not only starts and failures
    pub screens: bool,
    /// events in one sending
    pub batch: i32,
    pub every_seconds: i32,
    /// how many may wait on the phone
    pub keep: i32,
}

impl Default for AppCountingDto {
    fn default() -> Self {
        Self { is_on: true, screens: true, batch: 20, every_seconds: 120, keep: 300 }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct AppSecurityDto {
    /// minutes without use before the app asks for the face or finger again; 0 = each time
    pub lock_after_minutes: i32,
    pub rooted: RootedPolicy,
}

impl Default for AppSecurityDto {
    fn default() -> Self {
        Self { lock_after_minutes: 5, rooted: RootedPolicy::Warn }
    }
}

/// All settings as the admin edits them. Every field has a default, so a row written by an older version still reads.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct AppSettingsDto {
    pub min_version: String,
    pub latest_version: String,
    pub links: AppLinksDto,
    pub request_timeout_ms: i32,
    pub features: AppFeaturesDto,
    pub counting: AppCountingDto,
    /// one line for everybody, in both languages or in none
    pub notice_en: String,
    pub notice_bn: String,
    pub security: AppSecurityDto,
}

impl Default for AppSettingsDto {
    fn default() -> Self {
        Self {
            min_version: "0.1.0".to_owned(),
            latest_version: "0.1.0".to_owned(),
            links: AppLinksDto::default(),
            request_timeout_ms: 15_000,
            features: AppFeaturesDto::default(),
            counting: AppCountingDto::default(),
            notice_en: String::new(),
            notice_bn: String::new(),
            security: AppSecurityDto::default(),
        }
    }
}

/// The same for the app, in one language.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct AppConfigDto {
    pub min_version: String,
    pub latest_version: String,
    pub links: AppLinksDto,
    pub request_timeout_ms: i32,
    pub features: AppFeaturesDto,
    pub counting: AppCountingDto,
    /// the other service the counts can be passed on to, by name: ask the person once, and send `visit` only after a yes
    pub passes_to: Option<String>,
    pub notice: Option<String>,
    pub security: AppSecurityDto,
}

// ---- counts ---------------------------------------------------------------------------------------------------------

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct AppEventDto {
    pub name: AppEventKind,
    /// only with `screen` and the three speeds
    #[serde(default)]
    #[ts(optional)]
    pub screen: Option<AppScreen>,
    /// only with the three speeds
    #[serde(default)]
    #[ts(optional)]
    pub grade: Option<AppGrade>,
    pub count: i32,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct AppEventsDto {
    pub platform: AppPlatform,
    /// of the app; empty on the website
    #[serde(default)]
    pub version: String,
    pub events: Vec<AppEventDto>,
    /// a number made for this visit and kept nowhere, sent only by somebody who agreed that the counts are passed on
    #[serde(default)]
    #[ts(optional)]
    pub visit: Option<String>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct AppCountDto {
    pub name: String,
    pub screen: String,
    pub grade: String,
    pub platform: String,
    pub hits: i64,
}

/// The counts of one day, all kinds of pages together.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct AppDayDto {
    pub day: String,
    pub web: i64,
    pub ios: i64,
    pub android: i64,
}

/// Where the counts are passed on to, if anywhere.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PassingOnDto {
    /// ANALYTICS_DRIVER
    pub driver: String,
    pub is_on: bool,
    /// since the last start of the server
    pub sent: u64,
    pub failed: u64,
    /// not sent because too many were waiting, or the other side did not answer
    pub dropped: u64,
}

/// What the other side said to a test.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PassingOnTestDto {
    pub is_good: bool,
    pub answer: String,
}

/// The admin's page: the settings and what website and app counted in the last 30 days.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct AppAdminDto {
    pub settings: AppSettingsDto,
    pub counts: Vec<AppCountDto>,
    /// pages opened, day by day
    pub days: Vec<AppDayDto>,
    pub passing_on: PassingOnDto,
}
