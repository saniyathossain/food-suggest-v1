//! Closed lists of the phone app.
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};
use ts_rs::TS;

/// What holds a session: a browser by its cookie, or the phone app by a bearer token.
#[derive(Debug, Clone, Copy, PartialEq, Eq, EnumIter, DeriveActiveEnum, Serialize, Deserialize, TS)]
#[ts(export)]
#[sea_orm(rs_type = "String", db_type = "Text")]
#[serde(rename_all = "snake_case")]
pub enum ClientKind {
    #[sea_orm(string_value = "web")]
    Web,
    #[sea_orm(string_value = "app")]
    App,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(rename_all = "snake_case")]
pub enum AppPlatform {
    Ios,
    Android,
}

impl AppPlatform {
    pub fn word(self) -> &'static str {
        match self {
            Self::Ios => "ios",
            Self::Android => "android",
        }
    }
}

/// What the app does on a phone whose protection was taken off (rooted, jailbroken).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(rename_all = "snake_case")]
pub enum RootedPolicy {
    Nothing,
    #[default]
    Warn,
    NoPersonalData,
}

/// What the app counts. Never who, never what somebody ate or has.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(rename_all = "snake_case")]
pub enum AppEventKind {
    Opened,
    Screen,
    CallFailed,
    Crashed,
    UpdateShown,
    /// opened on a phone whose protection was taken off, or one that is only pretended (an emulator)
    Rooted,
}

impl AppEventKind {
    pub fn word(self) -> &'static str {
        match self {
            Self::Opened => "opened",
            Self::Screen => "screen",
            Self::CallFailed => "call_failed",
            Self::Crashed => "crashed",
            Self::UpdateShown => "update_shown",
            Self::Rooted => "rooted",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(rename_all = "snake_case")]
pub enum AppScreen {
    Today,
    Foods,
    Food,
    Recipes,
    Recipe,
    Plan,
    Log,
    Fasting,
    Account,
    More,
}

impl AppScreen {
    pub fn word(self) -> &'static str {
        match self {
            Self::Today => "today",
            Self::Foods => "foods",
            Self::Food => "food",
            Self::Recipes => "recipes",
            Self::Recipe => "recipe",
            Self::Plan => "plan",
            Self::Log => "log",
            Self::Fasting => "fasting",
            Self::Account => "account",
            Self::More => "more",
        }
    }
}
