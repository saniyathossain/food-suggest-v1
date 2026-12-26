use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// Where somebody can fast: a district of Bangladesh or a city of the world.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "places")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub code: String,
    pub country_code: String,
    #[sea_orm(column_type = "JsonBinary")]
    pub name: Json,
    /// tells two places of one name apart
    pub region: Option<String>,
    pub latitude: f64,
    pub longitude: f64,
    /// IANA name, such as "Europe/London"
    pub timezone: String,
    pub population: i32,
    /// every spelling a search should match, in small letters
    pub search: String,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
