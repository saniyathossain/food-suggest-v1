//! Writes for the treat day: a person's choice, one day moved, and the admin's list of favourites. Reads are in the catalogue.
use super::{CatalogRepository, ProfileRepository};
use crate::app::enums::TreatMeal;
use crate::app::exceptions::AppError;
use crate::app::models::{profile, treat_dish};
use sea_orm::ActiveValue::{NotSet, Set};
use sea_orm::{ActiveModelTrait, EntityTrait, IntoActiveModel, TransactionTrait};

/// What a person chose. `weekday` None = off.
#[derive(Debug, Clone)]
pub struct TreatFields {
    pub weekday: Option<i16>,
    pub meal: TreatMeal,
    pub food_id: Option<i32>,
    pub asked: bool,
}

impl ProfileRepository {
    pub async fn save_treat_day(&self, user_id: i32, profile_id: i32, fields: TreatFields) -> Result<(), AppError> {
        let found = self.owned(user_id, profile_id).await?;
        let same_weekday = found.treat_weekday == fields.weekday;
        let mut model: profile::ActiveModel = found.into();
        model.treat_weekday = Set(fields.weekday);
        model.treat_meal = Set(fields.meal);
        model.treat_food_id = Set(fields.food_id);
        model.treat_asked = Set(fields.asked);
        // a moved day belongs to the weekday it was moved from
        if !same_weekday {
            model.treat_moved_from = Set(None);
            model.treat_moved_to = Set(None);
        }
        model.update(&self.db).await?;
        Ok(())
    }

    /// `to` None = back to the usual day.
    pub async fn move_treat_day(&self, user_id: i32, profile_id: i32, from: String, to: Option<String>) -> Result<(), AppError> {
        let mut model: profile::ActiveModel = self.owned(user_id, profile_id).await?.into();
        model.treat_moved_from = Set(to.as_ref().map(|_| from));
        model.treat_moved_to = Set(to);
        model.update(&self.db).await?;
        Ok(())
    }
}

impl CatalogRepository {
    pub async fn add_treat_dish(&self, dish: treat_dish::Model) -> Result<i32, AppError> {
        let mut row = dish.into_active_model().reset_all();
        row.id = NotSet;
        let saved = row.insert(&self.db).await?;
        self.flush().await;
        Ok(saved.id)
    }

    /// The favourites as they should be, all or nothing.
    pub async fn save_treat_dishes(&self, dishes: Vec<treat_dish::Model>) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        for dish in dishes {
            dish.into_active_model().reset_all().update(&transaction).await?;
        }
        transaction.commit().await?;
        self.flush().await;
        Ok(())
    }

    pub async fn delete_treat_dish(&self, id: i32) -> Result<(), AppError> {
        let done = treat_dish::Entity::delete_by_id(id).exec(&self.db).await?;
        if done.rows_affected == 0 {
            return Err(AppError::NotFound("dish"));
        }
        self.flush().await;
        Ok(())
    }
}
