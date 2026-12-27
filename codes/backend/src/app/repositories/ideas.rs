//! The admin's switches for moods and ways of cooking, and what a spoon or a cup weighs. Reads are in the catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::{dish_pattern, food_measure, mood};
use crate::app::support::clock::today;
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, EntityTrait, IntoActiveModel};

/// What changes about a measure; None = as it was.
#[derive(Debug, Clone, Copy)]
pub struct MeasureFields {
    pub grams: Option<i16>,
    pub checked: Option<bool>,
    /// who checked it; None = the admin token
    pub by: Option<i32>,
}

impl CatalogRepository {
    /// A new weight has to be checked anew, unless it is checked in the same breath.
    pub async fn save_measure(&self, id: i32, fields: MeasureFields) -> Result<(), AppError> {
        let row = food_measure::Entity::find_by_id(id).one(&self.db).await?.ok_or(AppError::NotFound("measure"))?;
        let is_new_weight = fields.grams.is_some_and(|grams| grams != row.grams);
        let is_checked = fields.checked.unwrap_or(row.checked_on.is_some() && !is_new_weight);
        let mut row = row.into_active_model();
        if let Some(grams) = fields.grams {
            row.grams = Set(grams);
        }
        if fields.checked.is_some() || is_new_weight {
            row.checked_on = Set(is_checked.then(today));
            row.checked_by = Set(fields.by.filter(|_| is_checked));
        }
        row.update(&self.db).await?;
        self.flush().await;
        Ok(())
    }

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
