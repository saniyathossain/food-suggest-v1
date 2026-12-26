use crate::app::enums::{CautionBasis, ModeStance};
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Something about a person other than a condition (pregnancy, age, a medicine) that changes how a mode fits them.
/// Shown only while `active`: a medical reviewer makes it visible.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "diet_mode_cautions")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub mode_id: i32,
    pub basis: CautionBasis,
    /// the enum value ("pregnant", "teen") or the medicine's generic slug
    pub key: String,
    #[sea_orm(column_type = "JsonBinary")]
    pub title: Json,
    pub stance: ModeStance,
    #[sea_orm(column_type = "JsonBinary")]
    pub reason: Json,
    pub source_id: Option<i32>,
    pub active: bool,
    pub reviewed_by: Option<i32>,
    pub reviewed_on: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
