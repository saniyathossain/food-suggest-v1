//! A dish somebody puts together: what goes in it, and what that comes to. One language per response; nothing of it is kept.
use crate::app::dtos::catalog::NutrientsDto;
use crate::app::dtos::content::RecipeFitDto;
use crate::app::dtos::meal::MeterDto;
use crate::app::enums::Measure;
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Clone, Serialize, Deserialize, TS)]
#[ts(export)]
pub struct DishPartAskDto {
    pub food: String,
    /// which form of the food was weighed (raw, boiled…); None = its usual one
    pub form: Option<String>,
    pub grams: i16,
}

#[derive(Debug, Clone, Serialize, Deserialize, TS)]
#[ts(export)]
pub struct DishAskDto {
    pub servings: i16,
    pub parts: Vec<DishPartAskDto>,
}

/// A form the food has figures for.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct DishFormDto {
    pub slug: String,
    pub name: String,
}

/// What one spoon, cup or piece of it weighs.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct DishMeasureDto {
    pub measure: Measure,
    pub grams: i16,
}

#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct DishPartDto {
    pub food: String,
    pub name: String,
    pub image: Option<String>,
    pub category: String,
    /// the form the figures are for: it has to be weighed in this one
    pub form: Option<String>,
    pub forms: Vec<DishFormDto>,
    pub grams: i16,
    /// of this form; empty where nobody has checked what one weighs
    pub measures: Vec<DishMeasureDto>,
    /// None = no source reports its energy
    pub kcal: Option<f32>,
    /// of the whole dish's energy (0 to 1)
    pub share: f32,
}

#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct DishFiguresDto {
    pub servings: i16,
    /// what goes in, as weighed; water lost in the pot changes the weight and not the energy
    pub grams: i32,
    pub total: NutrientsDto,
    pub each: NutrientsDto,
    /// one serving against a typical adult's day, limits first then goals
    pub meters: Vec<MeterDto>,
    pub parts: Vec<DishPartDto>,
    /// how the dish sits with each condition: its strictest ingredient decides
    pub fit: Vec<RecipeFitDto>,
    /// ingredients without a figure for their energy: the sum is too low by these
    pub uncounted: Vec<String>,
    /// asked for, but no longer in the catalogue
    pub gone: Vec<String>,
    pub note: String,
}

/// An ingredient of a kept dish, with its name so that the list can be read at once.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct KeptPartDto {
    pub food: String,
    pub name: String,
    pub form: Option<String>,
    pub grams: i16,
}

/// A dish kept in the account.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct KeptDishDto {
    /// the client's own key for it
    pub key: String,
    pub name: String,
    pub servings: i16,
    pub method: String,
    /// of one serving; None = nothing in it has a figure
    pub kcal: Option<i32>,
    pub parts: Vec<KeptPartDto>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct KeptDishesDto {
    /// the last changed first
    pub dishes: Vec<KeptDishDto>,
    /// how many the tier keeps; None = no limit
    pub most: Option<i32>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct DishInputDto {
    #[serde(default)]
    pub name: String,
    #[serde(default)]
    pub method: String,
    pub servings: i16,
    pub parts: Vec<DishPartAskDto>,
}

/// What a spoon, a cup or a piece weighs, for the admin's list.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MeasureRowDto {
    pub id: i32,
    pub food: String,
    pub form: String,
    pub measure: Measure,
    pub grams: i16,
    /// the day somebody checked it; None = a draft nobody is shown
    pub checked_on: Option<String>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct MeasurePatchDto {
    #[ts(optional)]
    pub grams: Option<i16>,
    #[ts(optional)]
    pub checked: Option<bool>,
}
