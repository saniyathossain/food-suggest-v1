use crate::app::enums::PairKind;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Two foods and how they relate when eaten together (`PairKind`), with a reason in both languages. Stored once per relation, in the
/// fixed order the table's CHECK expects (first_food_id < second_food_id).
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "food_pairs")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub first_food_id: i32,
    pub second_food_id: i32,
    pub relation: PairKind,
    #[sea_orm(column_type = "JsonBinary")]
    pub reason: Json,
    pub source_id: Option<i32>,
    pub active: bool,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
