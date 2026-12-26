use crate::app::enums::MenuPart;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A dish of a mode's meal in one of its menus: a food or a recipe, in order of preference within its part.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "diet_mode_dishes")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub slot_id: i32,
    pub set_no: i16,
    pub part: MenuPart,
    pub food_id: Option<i32>,
    pub recipe_id: Option<i32>,
    pub sort: i16,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
