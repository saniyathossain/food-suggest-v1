use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A favourite for the treat day, with a lighter dish from the home kitchen.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "treat_dishes")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub food_id: i32,
    /// a food whose rules count here too
    pub judged_as: Option<i32>,
    /// leads at lunch and dinner; the others lead in the evening
    pub is_main: bool,
    /// what it usually holds besides the food's own allergens (closed list of Allergen values)
    #[sea_orm(column_type = "JsonBinary")]
    pub allergens: Json,
    pub beside_recipe_id: Option<i32>,
    pub swap_recipe_id: i32,
    pub sort: i16,
    pub active: bool,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
