use crate::app::enums::{Gender, Kinship, Madhab, NightRule, Pregnancy, TreatMeal};
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A person on an account (self or family) with their medical background.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "profiles")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub user_id: i32,
    pub name: String,
    pub relation: Kinship,
    pub birth_year: Option<i16>,
    pub gender: Gender,
    pub country: String,
    pub pregnancy: Pregnancy,
    pub mode: String,
    #[sea_orm(column_type = "JsonBinary")]
    pub allergies: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub surgeries: Json,
    pub sort: i32,
    #[serde(default)]
    pub height_cm: Option<i16>,
    #[serde(default)]
    pub waist_cm: Option<i16>,
    #[serde(default)]
    pub activity: Option<crate::app::enums::Activity>,
    #[serde(default)]
    pub sleep_hours: Option<f32>,
    #[serde(default)]
    pub budget: Option<crate::app::enums::Budget>,
    /// closed list of Allergen values
    #[sea_orm(column_type = "JsonBinary")]
    pub allergens: Json,
    /// where the person fasts; None = not chosen, so no time is shown
    #[serde(default)]
    pub place: Option<String>,
    /// school of law; None = not said
    #[serde(default)]
    pub madhab: Option<Madhab>,
    /// how times are worked out; None = as the country does
    #[serde(default)]
    pub time_method: Option<String>,
    /// None = the middle of the night
    #[serde(default)]
    pub night_rule: Option<NightRule>,
    /// the weekday of the treat day, 0 = Sunday; None = off
    #[serde(default)]
    pub treat_weekday: Option<i16>,
    #[serde(default)]
    pub treat_meal: TreatMeal,
    /// the favourite they picked; None = the first one that suits them
    #[serde(default)]
    pub treat_food_id: Option<i32>,
    /// they said they have asked their doctor
    #[serde(default)]
    pub treat_asked: bool,
    /// one treat day moved: the date it would have been, and the date it is
    #[serde(default)]
    pub treat_moved_from: Option<String>,
    #[serde(default)]
    pub treat_moved_to: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
