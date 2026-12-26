use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Something fried or sweet for now and then, with what to have instead.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "diet_mode_treats")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub mode_id: i32,
    pub food_id: i32,
    /// a food whose rules count here too
    pub judged_as: Option<i32>,
    pub swap_food_id: Option<i32>,
    pub swap_recipe_id: Option<i32>,
    #[sea_orm(column_type = "JsonBinary")]
    pub note: Json,
    pub sort: i16,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
