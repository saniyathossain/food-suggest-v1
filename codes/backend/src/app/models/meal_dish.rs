use crate::app::enums::MealTime;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A dish a person ate, with its parts as they were that day.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "meal_dishes")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub profile_id: i32,
    /// one of our recipes; None = somebody's own dish
    pub recipe_id: Option<i32>,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    /// how many servings `parts` make
    pub servings: i16,
    /// [{ food: slug, form: slug|null, grams }]
    #[sea_orm(column_type = "JsonBinary")]
    pub parts: Json,
    /// how many of the servings were eaten
    pub eaten: f32,
    pub eaten_on: String,
    pub meal: MealTime,
    pub client_key: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
