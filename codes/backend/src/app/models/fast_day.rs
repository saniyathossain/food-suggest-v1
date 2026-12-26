use crate::app::enums::{FastKind, FastStance};
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Days people fast on, or must not: a weekday, or a stretch of a lunar month.
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "fast_days")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub slug: String,
    pub kind: FastKind,
    /// weekly: 0 = Sunday
    pub weekday: Option<i16>,
    /// lunar: None = every month
    pub month: Option<i16>,
    pub first: Option<i16>,
    pub last: Option<i16>,
    /// any so many of these days; None = each of them
    pub pick: Option<i16>,
    pub stance: FastStance,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub reason: Json,
    pub source_id: Option<i32>,
    pub active: bool,
    pub sort: i32,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
