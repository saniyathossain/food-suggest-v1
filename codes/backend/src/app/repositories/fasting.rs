//! Sehri and iftar times. They are read by district and range (30 small rows), so they stay out of the cached catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::{fast_season, fast_time};
use sea_orm::sea_query::OnConflict;
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, ColumnTrait, EntityTrait, IntoActiveModel, QueryFilter, QueryOrder, QuerySelect, TransactionTrait};

impl CatalogRepository {
    /// One district's times from one day to another, in order.
    pub async fn fast_times(&self, district: &str, from: &str, to: &str) -> Result<Vec<fast_time::Model>, AppError> {
        Ok(fast_time::Entity::find()
            .filter(fast_time::Column::DistrictCode.eq(district))
            .filter(fast_time::Column::Day.between(from, to))
            .order_by_asc(fast_time::Column::Day)
            .all(&self.db)
            .await?)
    }

    /// Every district's times in a range (to compare an import with what is saved).
    pub async fn all_fast_times(&self, from: &str, to: &str) -> Result<Vec<fast_time::Model>, AppError> {
        Ok(fast_time::Entity::find().filter(fast_time::Column::Day.between(from, to)).all(&self.db).await?)
    }

    /// How many districts have times, for each day that has any.
    pub async fn fast_time_coverage(&self) -> Result<Vec<(String, i64)>, AppError> {
        Ok(fast_time::Entity::find()
            .select_only()
            .column(fast_time::Column::Day)
            .column_as(fast_time::Column::DistrictCode.count(), "districts")
            .group_by(fast_time::Column::Day)
            .into_tuple()
            .all(&self.db)
            .await?)
    }

    /// Saves a checked table and stamps the season, both or neither.
    pub async fn save_fast_times(&self, season_id: i32, times: Vec<fast_time::Model>, on: &str) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        let mut newer = OnConflict::columns([fast_time::Column::DistrictCode, fast_time::Column::Day]);
        newer.update_columns([fast_time::Column::SehriEnds, fast_time::Column::Fajr, fast_time::Column::Iftar]);
        fast_time::Entity::insert_many(times.into_iter().map(|row| fast_time::ActiveModel {
            district_code: Set(row.district_code),
            day: Set(row.day),
            sehri_ends: Set(row.sehri_ends),
            fajr: Set(row.fajr),
            iftar: Set(row.iftar),
        }))
        .on_conflict(newer)
        .exec_without_returning(&transaction)
        .await?;
        let found = fast_season::Entity::find_by_id(season_id).one(&transaction).await?.ok_or(AppError::NotFound("season"))?;
        let mut season = found.into_active_model();
        season.times_on = Set(Some(on.to_owned()));
        season.update(&transaction).await?;
        transaction.commit().await?;
        self.flush().await;
        Ok(())
    }
}
