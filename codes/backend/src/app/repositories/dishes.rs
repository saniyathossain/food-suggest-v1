//! The dishes an account keeps. Every query names the account, so nobody reaches another's.
use crate::app::exceptions::AppError;
use crate::app::models::{dish, user};
use crate::app::support::clock::now;
use sea_orm::ActiveValue::{NotSet, Set};
use sea_orm::{ActiveModelTrait, ColumnTrait, DatabaseConnection, EntityTrait, IntoActiveModel, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect, TransactionTrait};
use serde_json::Value;

/// Most dishes any account keeps, whatever its tier says (keeps a runaway client from filling the table).
const MOST_DISHES: u64 = 200;

/// What a dish form saves (validated before it gets here).
#[derive(Debug, Clone)]
pub struct DishFields {
    pub name: String,
    pub servings: i16,
    pub method: String,
    pub parts: Value,
}

pub struct DishRepository {
    db: DatabaseConnection,
}

impl DishRepository {
    pub fn new(db: DatabaseConnection) -> Self {
        Self { db }
    }

    /// The last changed first.
    pub async fn of(&self, user_id: i32) -> Result<Vec<dish::Model>, AppError> {
        Ok(dish::Entity::find().filter(dish::Column::UserId.eq(user_id)).order_by_desc(dish::Column::ChangedAt).order_by_desc(dish::Column::Id).limit(MOST_DISHES).all(&self.db).await?)
    }

    /// Keeps a dish under the client's own key: a known one is changed, a new one is added while the tier has room (`most`; None = no limit).
    pub async fn keep(&self, user_id: i32, key: &str, most: Option<u64>, fields: DishFields) -> Result<dish::Model, AppError> {
        let transaction = self.db.begin().await?;
        // the account's row is locked while its dishes are counted: many sendings at one moment cannot pass the limit together
        user::Entity::find_by_id(user_id).lock_exclusive().one(&transaction).await?;
        let known = dish::Entity::find().filter(dish::Column::UserId.eq(user_id)).filter(dish::Column::ClientKey.eq(key)).one(&transaction).await?;
        let saved = if let Some(known) = known {
            let mut row = known.into_active_model();
            row.name = Set(fields.name);
            row.servings = Set(fields.servings);
            row.method = Set(fields.method);
            row.parts = Set(fields.parts);
            row.changed_at = Set(now());
            row.update(&transaction).await?
        } else {
            let held = dish::Entity::find().filter(dish::Column::UserId.eq(user_id)).count(&transaction).await?;
            if held >= most.unwrap_or(MOST_DISHES).min(MOST_DISHES) {
                return Err(AppError::Upgrade("dishes"));
            }
            let row = dish::ActiveModel {
                id: NotSet,
                user_id: Set(user_id),
                client_key: Set(key.to_owned()),
                name: Set(fields.name),
                servings: Set(fields.servings),
                method: Set(fields.method),
                parts: Set(fields.parts),
                changed_at: Set(now()),
            };
            row.insert(&transaction).await?
        };
        transaction.commit().await?;
        Ok(saved)
    }

    /// One that is gone already is no error: a phone sends again until an answer comes.
    pub async fn delete(&self, user_id: i32, key: &str) -> Result<(), AppError> {
        dish::Entity::delete_many().filter(dish::Column::UserId.eq(user_id)).filter(dish::Column::ClientKey.eq(key)).exec(&self.db).await?;
        Ok(())
    }
}
