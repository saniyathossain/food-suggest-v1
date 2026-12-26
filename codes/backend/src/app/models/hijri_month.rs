use crate::app::enums::SeasonStatus;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// The day a lunar month begins in a country: expected until the moon is seen.
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "hijri_months")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub country_code: String,
    pub year: i16,
    /// 1 = Muharram
    pub month: i16,
    /// ISO date
    pub first_day: String,
    pub status: SeasonStatus,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
