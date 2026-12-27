//! The dishes in the meal log: one row for a dish that was eaten, with its parts as they were that day.
use super::meals::{has_room, MealLogRepository, EXPORT_LIMIT};
use crate::app::enums::MealTime;
use crate::app::exceptions::AppError;
use crate::app::models::{meal_dish, profile};
use sea_orm::ActiveValue::{NotSet, Set};
use sea_orm::{ActiveModelTrait, ColumnTrait, EntityTrait, QueryFilter, QueryOrder, QuerySelect, TransactionTrait};
use serde_json::Value;

/// What the "I ate this" form saves (validated before it gets here).
#[derive(Debug, Clone)]
pub struct MealDishFields {
    pub recipe_id: Option<i32>,
    pub name: Value,
    pub servings: i16,
    pub parts: Value,
    pub eaten: f32,
    pub eaten_on: String,
    pub meal: MealTime,
    /// the client's own key: a dish sent again is found, not added
    pub client_key: Option<String>,
}

impl MealLogRepository {
    /// From one day up to another (both included), oldest first.
    pub async fn dishes_between(&self, user_id: i32, profile_id: i32, from: &str, to: &str) -> Result<Vec<meal_dish::Model>, AppError> {
        self.owned(user_id, profile_id).await?;
        Ok(meal_dish::Entity::find()
            .filter(meal_dish::Column::ProfileId.eq(profile_id))
            .filter(meal_dish::Column::EatenOn.gte(from))
            .filter(meal_dish::Column::EatenOn.lte(to))
            .order_by_asc(meal_dish::Column::EatenOn)
            .order_by_asc(meal_dish::Column::Id)
            .all(&self.db)
            .await?)
    }

    /// Every dish every person of an account ate (for the data export), at most as many as one export carries.
    pub async fn every_dish(&self, user_id: i32) -> Result<Vec<meal_dish::Model>, AppError> {
        let ids = self.people(user_id).await?;
        if ids.is_empty() {
            return Ok(Vec::new());
        }
        Ok(meal_dish::Entity::find().filter(meal_dish::Column::ProfileId.is_in(ids)).order_by_asc(meal_dish::Column::ProfileId).order_by_asc(meal_dish::Column::EatenOn).order_by_asc(meal_dish::Column::Id).limit(EXPORT_LIMIT).all(&self.db).await?)
    }

    pub async fn add_dish(&self, user_id: i32, profile_id: i32, fields: MealDishFields) -> Result<i32, AppError> {
        let transaction = self.db.begin().await?;
        profile::Entity::find_by_id(profile_id).filter(profile::Column::UserId.eq(user_id)).lock_exclusive().one(&transaction).await?.ok_or(AppError::NotFound("profile"))?;
        if let Some(key) = fields.client_key.as_deref() {
            let known = meal_dish::Entity::find().filter(meal_dish::Column::ProfileId.eq(profile_id)).filter(meal_dish::Column::ClientKey.eq(key)).one(&transaction).await?;
            if let Some(known) = known {
                return Ok(known.id);
            }
        }
        has_room(&transaction, profile_id, &fields.eaten_on).await?;
        let row = meal_dish::ActiveModel {
            id: NotSet,
            profile_id: Set(profile_id),
            recipe_id: Set(fields.recipe_id),
            name: Set(fields.name),
            servings: Set(fields.servings),
            parts: Set(fields.parts),
            eaten: Set(fields.eaten),
            eaten_on: Set(fields.eaten_on),
            meal: Set(fields.meal),
            client_key: Set(fields.client_key),
        };
        let saved = row.insert(&transaction).await?;
        transaction.commit().await?;
        Ok(saved.id)
    }

    pub async fn delete_dish(&self, user_id: i32, profile_id: i32, entry_id: i32) -> Result<(), AppError> {
        self.owned(user_id, profile_id).await?;
        let removed = meal_dish::Entity::delete_many().filter(meal_dish::Column::Id.eq(entry_id)).filter(meal_dish::Column::ProfileId.eq(profile_id)).exec(&self.db).await?;
        if removed.rows_affected == 0 { Err(AppError::NotFound("entry")) } else { Ok(()) }
    }
}
