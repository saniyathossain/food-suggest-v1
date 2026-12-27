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

/// Declares a closed list that travels as one lower-case word: over HTTP, in the counts table and to whoever the counts are passed on to.
macro_rules! counted_word {
    ($(#[$doc:meta])* $name:ident { $($(#[$note:meta])* $variant:ident => $text:tt),+ $(,)? }) => {
        $(#[$doc])*
        #[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize, TS)]
        #[ts(export)]
        pub enum $name { $($(#[$note])* #[serde(rename = $text)] $variant),+ }

        impl $name {
            pub const ALL: &'static [Self] = &[$(Self::$variant),+];

            pub const fn word(self) -> &'static str {
                match self { $(Self::$variant => $text),+ }
            }
        }
    };
}

counted_word!(AppPlatform { Ios => "ios", Android => "android", Web => "web" });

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

counted_word!(
    /// What website and app count. Never who, never what somebody ate or has.
    AppEventKind {
        Opened => "opened",
        Screen => "screen",
        CallFailed => "call_failed",
        Crashed => "crashed",
        UpdateShown => "update_shown",
        /// opened on a phone whose protection was taken off, or one that is only pretended (an emulator)
        Rooted => "rooted",
        SignedUp => "signed_up",
        PlanMade => "plan_made",
        /// a dish of the recipe maker was added up
        DishCounted => "dish_counted",
        /// a dish was put together for a mood
        IdeaMade => "idea_made",
        /// the website was put on the home screen
        Installed => "installed",
        /// how long the largest thing of a page took to show (LCP)
        SpeedPaint => "speed_paint",
        /// how long a page took to answer a touch (INP)
        SpeedReply => "speed_reply",
        /// how much a page moved under the finger (CLS)
        SpeedShift => "speed_shift",
    }
);

impl AppEventKind {
    /// Whether it says on which kind of page it happened.
    pub const fn names_screen(self) -> bool {
        matches!(self, Self::Screen) || self.is_graded()
    }

    /// Whether it is a measurement: counted as good, fair or poor, never as a number of somebody's.
    pub const fn is_graded(self) -> bool {
        matches!(self, Self::SpeedPaint | Self::SpeedReply | Self::SpeedShift)
    }
}

counted_word!(
    /// Kinds of pages. An illness, a medicine, a food or a dish is never named: `/condition/diabetes` is `condition`.
    AppScreen {
        Today => "today",
        Foods => "foods",
        Food => "food",
        Recipes => "recipes",
        Recipe => "recipe",
        Cook => "cook",
        Maker => "maker",
        Idea => "idea",
        Plan => "plan",
        Log => "log",
        Fasting => "fasting",
        Medicines => "medicines",
        Medicine => "medicine",
        Condition => "condition",
        Read => "read",
        Article => "article",
        Bmi => "bmi",
        Pricing => "pricing",
        SignIn => "sign_in",
        Account => "account",
        More => "more",
    }
);

counted_word!(
    /// A speed against the limits of web.dev (Core Web Vitals).
    AppGrade { Good => "good", Fair => "fair", Poor => "poor" }
);
