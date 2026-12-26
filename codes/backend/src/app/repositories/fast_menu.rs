//! Writes for a mode's menus: add, move and remove a dish. Reads are in the catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::diet_mode_dish;
use sea_orm::{ActiveModelTrait, ActiveValue::NotSet, EntityTrait, IntoActiveModel, TransactionTrait};

impl CatalogRepository {
    pub async fn add_menu_dish(&self, dish: diet_mode_dish::Model) -> Result<i32, AppError> {
        let mut row = dish.into_active_model().reset_all();
        row.id = NotSet;
        let saved = row.insert(&self.db).await?;
        self.flush().await;
        Ok(saved.id)
    }

    /// The dishes of one part in their new order, all or nothing.
    pub async fn save_menu_dishes(&self, dishes: Vec<diet_mode_dish::Model>) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        for dish in dishes {
            dish.into_active_model().reset_all().update(&transaction).await?;
        }
        transaction.commit().await?;
        self.flush().await;
        Ok(())
    }

    pub async fn delete_menu_dish(&self, id: i32) -> Result<(), AppError> {
        let done = diet_mode_dish::Entity::delete_by_id(id).exec(&self.db).await?;
        if done.rows_affected == 0 {
            return Err(AppError::NotFound("dish"));
        }
        self.flush().await;
        Ok(())
    }
}
