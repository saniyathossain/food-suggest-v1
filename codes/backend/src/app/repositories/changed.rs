//! When the catalogue's pages last changed: a question of the sitemap only, so it is not part of the snapshot.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use sea_orm::{ConnectionTrait, DbBackend, Statement};
use std::collections::HashMap;

impl CatalogRepository {
    /// The day each page about one thing last changed (path to YYYY-MM-DD), for the sitemap.
    pub async fn changed_days(&self) -> Result<HashMap<String, String>, AppError> {
        let sql = "SELECT '/condition/' || slug AS path, to_char(updated_at, 'YYYY-MM-DD') AS day FROM conditions WHERE active \
                   UNION ALL SELECT '/food/' || slug, to_char(updated_at, 'YYYY-MM-DD') FROM foods WHERE active \
                   UNION ALL SELECT '/recipe/' || slug, to_char(updated_at, 'YYYY-MM-DD') FROM recipes WHERE published \
                   UNION ALL SELECT '/read/' || slug, to_char(updated_at, 'YYYY-MM-DD') FROM posts WHERE published";
        let rows = self.db.query_all_raw(Statement::from_string(DbBackend::Postgres, sql)).await?;
        rows.iter().map(|row| Ok((row.try_get("", "path")?, row.try_get("", "day")?))).collect()
    }
}
