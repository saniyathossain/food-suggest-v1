use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A food as the kitchen speaks of it, and how much of it one person gets.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "dish_foods")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub food_id: i32,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    pub grams: i16,
    pub form: Option<String>,
    pub counted: f32,
    pub piece: Option<i16>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
