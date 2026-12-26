use crate::app::enums::Madhab;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// What a school of law says about a fast. Hidden until a scholar has read it.
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "fast_day_notes")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub fast_slug: String,
    #[sea_orm(primary_key, auto_increment = false)]
    pub madhab: Madhab,
    #[sea_orm(column_type = "JsonBinary")]
    pub note: Json,
    pub active: bool,
    /// the scholar's name
    pub reviewed_by: Option<String>,
    pub reviewed_on: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
