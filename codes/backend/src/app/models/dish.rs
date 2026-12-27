use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A dish somebody put together, kept in their account.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "dishes")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i32,
    pub user_id: i32,
    /// the client's own name for it: sent twice, it is one dish
    pub client_key: String,
    pub name: String,
    pub servings: i16,
    pub method: String,
    /// [{ food: slug, form: slug|null, grams }]
    #[sea_orm(column_type = "JsonBinary")]
    pub parts: Json,
    /// seconds since 1970
    pub changed_at: i64,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
