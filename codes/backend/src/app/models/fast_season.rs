use crate::app::enums::SeasonStatus;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// When a fast is due in a country. The first day is expected until the moon is seen.
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "fast_seasons")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub mode_id: i32,
    pub country_code: String,
    pub hijri_year: i16,
    /// ISO date of the first fast
    pub first_day: String,
    pub days: i16,
    pub status: SeasonStatus,
    /// who published the sehri and iftar times
    #[serde(default)]
    pub source_id: Option<i32>,
    /// ISO date the times were last loaded
    #[serde(default)]
    pub times_on: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
