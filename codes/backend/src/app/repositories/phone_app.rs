//! The phone app's settings (one row) and its counts per day.
use crate::app::contracts::CountedLine;
use crate::app::dtos::app::{AppCountDto, AppDayDto, AppSettingsDto};
use crate::app::enums::AppPlatform;
use crate::app::exceptions::AppError;
use sea_orm::{ConnectionTrait, DatabaseConnection, DbBackend, Statement, Value};

pub struct PhoneAppRepository {
    db: DatabaseConnection,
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
    pub async fn count(&self, day: &str, platform: AppPlatform, version: &str, lines: &[CountedLine]) -> Result<(), AppError> {
        let names: Vec<String> = lines.iter().map(|line| line.name.word().to_owned()).collect();
        let screens: Vec<String> = lines.iter().map(|line| line.screen.map_or("", |screen| screen.word()).to_owned()).collect();
        let grades: Vec<String> = lines.iter().map(|line| line.grade.map_or("", |grade| grade.word()).to_owned()).collect();
        let counts: Vec<i64> = lines.iter().map(|line| i64::from(line.count)).collect();
        let sql = "INSERT INTO app_events_daily (day, name, screen, grade, platform, version, hits) \
                   SELECT $1, name, screen, grade, $2, $3, sum(hits)::bigint FROM unnest($4::text[], $5::text[], $6::text[], $7::bigint[]) AS sent (name, screen, grade, hits) \
                   GROUP BY name, screen, grade ORDER BY name, screen, grade \
                   ON CONFLICT (day, name, screen, platform, version, grade) DO UPDATE SET hits = app_events_daily.hits + excluded.hits";
        self.db.execute_raw(statement(sql, vec![day.into(), platform.word().into(), version.into(), names.into(), screens.into(), grades.into(), counts.into()])).await?;
        Ok(())
    }

    pub async fn counts_since(&self, day: &str) -> Result<Vec<AppCountDto>, AppError> {
        let sql = "SELECT name, screen, grade, platform, sum(hits)::bigint AS hits FROM app_events_daily WHERE day >= $1 GROUP BY name, screen, grade, platform ORDER BY hits DESC, name, screen, grade, platform";
        let rows = self.db.query_all_raw(statement(sql, vec![day.into()])).await?;
        rows.iter()
            .map(|row| Ok(AppCountDto { name: row.try_get("", "name")?, screen: row.try_get("", "screen")?, grade: row.try_get("", "grade")?, platform: row.try_get("", "platform")?, hits: row.try_get("", "hits")? }))
            .collect()
    }

    /// Pages opened on each day since `day`; a day without any is left out.
    pub async fn pages_by_day(&self, day: &str) -> Result<Vec<AppDayDto>, AppError> {
        let sql = "SELECT day, coalesce(sum(hits) FILTER (WHERE platform = 'web'), 0)::bigint AS web, coalesce(sum(hits) FILTER (WHERE platform = 'ios'), 0)::bigint AS ios, \
                   coalesce(sum(hits) FILTER (WHERE platform = 'android'), 0)::bigint AS android FROM app_events_daily WHERE day >= $1 AND name = 'screen' GROUP BY day ORDER BY day";
        let rows = self.db.query_all_raw(statement(sql, vec![day.into()])).await?;
        rows.iter().map(|row| Ok(AppDayDto { day: row.try_get("", "day")?, web: row.try_get("", "web")?, ios: row.try_get("", "ios")?, android: row.try_get("", "android")? })).collect()
    }

    /// Takes away the counts from before `day`.
    pub async fn prune(&self, day: &str) -> Result<u64, AppError> {
        Ok(self.db.execute_raw(statement("DELETE FROM app_events_daily WHERE day < $1", vec![day.into()])).await?.rows_affected())
    }
}
