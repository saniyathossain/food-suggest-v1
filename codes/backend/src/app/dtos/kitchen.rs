//! A dish somebody puts together: what goes in it, and what that comes to. One language per response; nothing of it is kept.
use crate::app::dtos::catalog::NutrientsDto;
use crate::app::dtos::content::RecipeFitDto;
use crate::app::dtos::meal::MeterDto;
use crate::app::enums::Spoon;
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

/// What one spoon of it weighs.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct DishSpoonDto {
    pub spoon: Spoon,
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
    /// only for what is all fat: a spoon of anything else weighs what nobody has checked yet
    pub spoons: Vec<DishSpoonDto>,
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
