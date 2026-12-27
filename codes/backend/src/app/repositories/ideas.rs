//! The admin's switches for moods and ways of cooking. Reads are in the catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::{dish_pattern, mood};
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, EntityTrait, IntoActiveModel};

impl CatalogRepository {
    pub async fn switch_mood(&self, id: i32, active: bool) -> Result<(), AppError> {
        let mut row = mood::Entity::find_by_id(id).one(&self.db).await?.ok_or(AppError::NotFound("mood"))?.into_active_model();
        row.active = Set(active);
        row.update(&self.db).await?;
        self.flush().await;
        Ok(())
    }

    pub async fn switch_pattern(&self, id: i32, active: bool) -> Result<(), AppError> {
        let mut row = dish_pattern::Entity::find_by_id(id).one(&self.db).await?.ok_or(AppError::NotFound("pattern"))?.into_active_model();
        row.active = Set(active);
        row.update(&self.db).await?;
        self.flush().await;
        Ok(())
    }
}
