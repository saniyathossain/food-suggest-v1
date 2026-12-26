use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// How a day's times are worked out from the sun, and the minutes of care that keep them on the safe side.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "time_methods")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub slug: String,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    /// degrees the sun is below the horizon at first light
    pub fajr_angle: f64,
    pub sehri_care: i16,
    pub fajr_care: i16,
    pub iftar_care: i16,
    /// made for this country and offered only there
    #[serde(default)]
    pub only_in: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
