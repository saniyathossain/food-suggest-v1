use crate::app::enums::CautionBasis;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Who is asked to see a doctor before turning the treat day on.
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "treat_ask_first")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub basis: CautionBasis,
    /// the enum value ("pregnant") or the medicine's generic slug
    pub key: String,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
