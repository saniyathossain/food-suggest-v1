use crate::app::enums::Measure;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// What a spoon, a cup or a piece of a food weighs in one of its forms. Shown only once somebody has checked it.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "food_measures")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub food_id: i32,
    pub form: String,
    pub measure: Measure,
    pub grams: i16,
    pub checked_by: Option<i32>,
    /// None = a draft nobody has checked
    pub checked_on: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
