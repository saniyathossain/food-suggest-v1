//! Places to fast in. There are tens of thousands, so they are asked for one by one or by the page and stay out of the cached catalogue.
use super::CatalogRepository;
use crate::app::exceptions::AppError;
use crate::app::models::place;
use sea_orm::sea_query::Order;
use sea_orm::{ColumnTrait, EntityTrait, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect};

/// The country whose districts stand first in the list.
const HOME: &str = "BD";

/// What somebody typed, inside a LIKE pattern: % and _ mean themselves.
fn plain(typed: &str) -> String {
    typed.replace('\\', "\\\\").replace('%', "\\%").replace('_', "\\_")
}

impl CatalogRepository {
    pub async fn place(&self, code: &str) -> Result<Option<place::Model>, AppError> {
        Ok(place::Entity::find_by_id(code).one(&self.db).await?)
    }

    /// One page of the places that hold every word typed, and how many there are. Names that start with it come first, then the
    /// districts of Bangladesh, then the biggest cities.
    pub async fn places(&self, typed: &str, from: u64, limit: u64) -> Result<(Vec<place::Model>, u64), AppError> {
        let mut found = place::Entity::find();
        for word in typed.split_whitespace() {
            found = found.filter(place::Column::Search.like(format!("%{}%", plain(word))));
        }
        let total = found.clone().count(&self.db).await?;
        if !typed.is_empty() {
            found = found.order_by(place::Column::Search.like(format!("{}%", plain(typed))), Order::Desc);
        }
        let rows = found
            .order_by(place::Column::CountryCode.eq(HOME), Order::Desc)
            .order_by_desc(place::Column::Population)
            .order_by_asc(place::Column::Code)
            .offset(from)
            .limit(limit)
            .all(&self.db)
            .await?;
        Ok((rows, total))
    }

    /// (code, latitude, longitude) of every place, or of those on one clock.
    pub async fn place_dots(&self, timezone: Option<&str>) -> Result<Vec<(String, f64, f64)>, AppError> {
        let mut found = place::Entity::find().select_only().columns([place::Column::Code, place::Column::Latitude, place::Column::Longitude]);
        if let Some(name) = timezone {
            found = found.filter(place::Column::Timezone.eq(name));
        }
        Ok(found.order_by_asc(place::Column::Code).into_tuple().all(&self.db).await?)
    }
}
