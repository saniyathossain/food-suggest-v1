use crate::app::enums::{Difficulty, RecipeKind};
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A way of cooking everybody here knows, with places for the foods. The shapes of its JSON are in services/ideas/shapes.rs.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "dish_patterns")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub slug: String,
    pub kind: RecipeKind,
    #[sea_orm(column_type = "JsonBinary")]
    pub title: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub summary: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub moods: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub slots: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub pantry: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub steps: Json,
    #[sea_orm(column_type = "JsonBinary")]
    pub tips: Json,
    pub prep_minutes: i16,
    pub cook_minutes: i16,
    pub difficulty: Difficulty,
    pub active: bool,
    pub sort: i32,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
