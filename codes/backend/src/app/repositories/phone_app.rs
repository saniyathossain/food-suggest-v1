//! The phone app's settings (one row) and its counts per day.
use crate::app::dtos::app::{AppCountDto, AppSettingsDto};
use crate::app::exceptions::AppError;
use sea_orm::{ConnectionTrait, DatabaseConnection, DbBackend, Statement, Value};

pub struct PhoneAppRepository {
    db: DatabaseConnection,
}

/// One line to add to the counts of a day.
pub struct AppHits {
    pub name: &'static str,
    pub screen: &'static str,
    pub count: i64,
}

fn statement(sql: &str, values: Vec<Value>) -> Statement {
    Statement::from_sql_and_values(DbBackend::Postgres, sql, values)
}

impl PhoneAppRepository {
    pub fn new(db: DatabaseConnection) -> Self {
        Self { db }
    }

    pub async fn settings(&self) -> Result<AppSettingsDto, AppError> {
        let row = self.db.query_one_raw(statement("SELECT value FROM app_settings WHERE id = 1", vec![])).await?;
        let value = match row {
            Some(row) => row.try_get::<serde_json::Value>("", "value")?,
            None => return Ok(AppSettingsDto::default()),
        };
        serde_json::from_value(value).map_err(|error| AppError::Internal(format!("app settings: {error}")))
    }

    pub async fn save(&self, settings: &AppSettingsDto) -> Result<(), AppError> {
        let value = serde_json::to_value(settings).map_err(|error| AppError::Internal(error.to_string()))?;
        self.db.execute_raw(statement("INSERT INTO app_settings (id, value) VALUES (1, $1) ON CONFLICT (id) DO UPDATE SET value = excluded.value", vec![value.into()])).await?;
        Ok(())
    }

    /// Adds a whole sending with one statement. Lines of the same kind are summed first: one INSERT may not touch a row twice.
    pub async fn count(&self, day: &str, platform: &str, version: &str, hits: &[AppHits]) -> Result<(), AppError> {
        let names: Vec<String> = hits.iter().map(|hit| hit.name.to_owned()).collect();
        let screens: Vec<String> = hits.iter().map(|hit| hit.screen.to_owned()).collect();
        let counts: Vec<i64> = hits.iter().map(|hit| hit.count).collect();
        let sql = "INSERT INTO app_events_daily (day, name, screen, platform, version, hits) \
                   SELECT $1, name, screen, $2, $3, sum(hits)::bigint FROM unnest($4::text[], $5::text[], $6::bigint[]) AS sent (name, screen, hits) GROUP BY name, screen ORDER BY name, screen \
                   ON CONFLICT (day, name, screen, platform, version) DO UPDATE SET hits = app_events_daily.hits + excluded.hits";
        self.db.execute_raw(statement(sql, vec![day.into(), platform.into(), version.into(), names.into(), screens.into(), counts.into()])).await?;
        Ok(())
    }

    pub async fn counts_since(&self, day: &str) -> Result<Vec<AppCountDto>, AppError> {
        let rows = self.db.query_all_raw(statement("SELECT name, screen, sum(hits)::bigint AS hits FROM app_events_daily WHERE day >= $1 GROUP BY name, screen ORDER BY hits DESC, name, screen", vec![day.into()])).await?;
        rows.iter().map(|row| Ok(AppCountDto { name: row.try_get("", "name")?, screen: row.try_get("", "screen")?, hits: row.try_get("", "hits")? })).collect()
    }
}
