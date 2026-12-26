//! Writes for fasting all year: corrected lunar months, kinds of fast and what the schools of law say. Reads are in the catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::{country, fast_day, fast_day_note, fast_season, hijri_month, time_method};
use sea_orm::sea_query::OnConflict;
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, EntityTrait, IntoActiveModel, Iterable, TransactionTrait};

impl CatalogRepository {
    /// Corrected months and the Ramadan seasons that move with them, all or nothing.
    pub async fn save_months(&self, months: Vec<hijri_month::Model>, seasons: Vec<fast_season::Model>) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        for month in months {
            month.into_active_model().reset_all().update(&transaction).await?;
        }
        for season in seasons {
            season.into_active_model().reset_all().update(&transaction).await?;
        }
        transaction.commit().await?;
        self.flush().await;
        Ok(())
    }

    pub async fn save_time_method(&self, method: time_method::Model) -> Result<(), AppError> {
        method.into_active_model().reset_all().update(&self.db).await?;
        self.flush().await;
        Ok(())
    }

    pub async fn save_country_times(&self, id: i32, method: &str, moon: &str) -> Result<(), AppError> {
        let changed = country::ActiveModel { id: Set(id), time_method: Set(Some(method.to_owned())), moon: Set(moon.to_owned()), ..Default::default() };
        changed.update(&self.db).await?;
        self.flush().await;
        Ok(())
    }

    pub async fn save_fast_day(&self, fast: fast_day::Model) -> Result<(), AppError> {
        let mut newer = OnConflict::column(fast_day::Column::Slug);
        newer.update_columns(fast_day::Column::iter().filter(|column| !matches!(column, fast_day::Column::Slug)));
        fast_day::Entity::insert(fast.into_active_model().reset_all()).on_conflict(newer).exec_without_returning(&self.db).await?;
        self.flush().await;
        Ok(())
    }

    pub async fn save_fast_note(&self, note: fast_day_note::Model) -> Result<(), AppError> {
        let mut newer = OnConflict::columns([fast_day_note::Column::FastSlug, fast_day_note::Column::Madhab]);
        newer.update_columns([fast_day_note::Column::Note, fast_day_note::Column::Active, fast_day_note::Column::ReviewedBy, fast_day_note::Column::ReviewedOn]);
        fast_day_note::Entity::insert(note.into_active_model().reset_all()).on_conflict(newer).exec_without_returning(&self.db).await?;
        self.flush().await;
        Ok(())
    }
}
