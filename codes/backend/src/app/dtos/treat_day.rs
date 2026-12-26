//! The treat day: one meal a week for a favourite, as one person sees it, and the admin's list of favourites.
use crate::app::dtos::fast_menu::{DishBriefDto, LeftOutDto};
use crate::app::enums::{Allergen, CautionBasis, TreatMeal, Verdict};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

/// A lighter dish from the home kitchen.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TreatRecipeDto {
    pub slug: String,
    pub name: String,
    pub image: Option<String>,
    pub minutes: i16,
}

/// A favourite that every condition and allergy of this person allows.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TreatPlateDto {
    pub slug: String,
    pub name: String,
    pub image: Option<String>,
    pub cutout: Option<String>,
    pub category: String,
    pub verdict: Verdict,
    /// what goes well beside it
    pub beside: Option<DishBriefDto>,
    /// what to have in its place
    pub lighter: Option<TreatRecipeDto>,
}

/// A favourite nobody has judged yet for some condition of this person, so it is not offered.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TreatUncheckedDto {
    pub name: String,
    pub conditions: Vec<String>,
}

/// Why to ask a doctor before turning it on.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TreatAskDto {
    pub basis: CautionBasis,
    /// "pregnant", or the medicine's slug
    pub key: String,
    /// the medicine's name
    pub name: Option<String>,
}

#[derive(Debug, Serialize, Clone, PartialEq, Eq, TS)]
#[ts(export)]
pub struct TreatNextDto {
    /// ISO date
    pub day: String,
    /// the date it would be without a move
    pub regular_day: String,
    pub is_today: bool,
    /// the dates it can be moved to, its own among them
    pub days: Vec<String>,
}

/// Absent from the plan for anybody under 18.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct TreatDayDto {
    pub on: bool,
    /// 0 = Sunday ... 6 = Saturday; Friday until they choose
    pub weekday: i16,
    pub meal: TreatMeal,
    /// the slug of the favourite they picked
    pub dish: Option<String>,
    /// the birth year is not known: it cannot be turned on yet
    pub needs_birth_year: bool,
    /// reasons to ask a doctor first; `asked` = they said they have
    pub ask_first: Vec<TreatAskDto>,
    pub asked: bool,
    /// it rests during Ramadan: the last day of the fast it waits for
    pub rests_until: Option<String>,
    pub next: Option<TreatNextDto>,
    /// the rest is empty until it is on and the doctor was asked where needed. Their pick, or the first that suits, leads.
    pub plates: Vec<TreatPlateDto>,
    pub lighter: Vec<TreatRecipeDto>,
    pub left_out: Vec<LeftOutDto>,
    pub unchecked: Vec<TreatUncheckedDto>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct TreatDayInputDto {
    /// null = off
    pub weekday: Option<i16>,
    pub meal: TreatMeal,
    pub dish: Option<String>,
    #[serde(default)]
    pub asked: bool,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct TreatMoveDto {
    pub day: String,
}

/// Admin: a favourite as it is stored.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct TreatDishAdminDto {
    pub id: i32,
    pub slug: String,
    pub name: String,
    pub judged_as: Option<String>,
    pub is_main: bool,
    pub allergens: Vec<Allergen>,
    pub beside: Option<String>,
    pub swap: String,
    pub active: bool,
    /// conditions without a rule for it: people who have one are not offered it
    pub missing: Vec<String>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct TreatAdminDto {
    pub dishes: Vec<TreatDishAdminDto>,
    /// favourites times active conditions, and how many of those pairs have no rule
    pub pairs: usize,
    pub missing: usize,
    /// two conditions, or one allergy, that leave no lighter dish at all
    pub gaps: Vec<String>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct TreatDishInputDto {
    pub food: String,
    pub judged_as: Option<String>,
    pub is_main: bool,
    pub allergens: Vec<Allergen>,
    pub beside: Option<String>,
    pub swap: String,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct TreatDishPatchDto {
    #[ts(optional)]
    pub active: Option<bool>,
    /// its new place in the order, from 0
    #[ts(optional)]
    pub place: Option<u16>,
}
