use crate::app::enums::Division;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A district sehri and iftar times are published for.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "districts")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub code: String,
    pub country_code: String,
    pub division: Division,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    /// the district town, about: only to check an imported time against the sun
    pub latitude: f64,
    pub longitude: f64,
    pub sort: i32,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
