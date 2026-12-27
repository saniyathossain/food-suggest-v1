use crate::app::enums::ClientKind;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// A signed-in browser or phone: only the SHA-256 of its token is kept.
#[derive(Clone, Debug, PartialEq, DeriveEntityModel, Serialize, Deserialize)]
#[sea_orm(table_name = "sessions")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub token_hash: String,
    pub user_id: i32,
    pub expires_at: i64,
    pub user_agent: String,
    /// what the owner names it by when they sign it out from elsewhere; given by the database
    pub id: i64,
    pub kind: ClientKind,
    /// the app's own number for its phone: signing in there again replaces this session
    pub device_id: Option<String>,
    pub device_name: String,
    /// YYYY-MM-DD
    pub last_seen_on: String,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
