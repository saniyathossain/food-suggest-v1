use crate::app::dtos::plan::{PlanDto, PlanRequest};
use crate::app::dtos::LocaleQuery;
use crate::app::exceptions::AppError;
use crate::app::http::controllers::fasting::follow_season;
use crate::app::http::controllers::places::chosen;
use crate::app::services::fast_place::Wish;
use crate::app::services::{CatalogIndex, PlanService};
use crate::bootstrap::AppState;
use axum::extract::{Query, State};
use axum::Json;

pub async fn build(
    State(state): State<AppState>,
    Query(query): Query<LocaleQuery>,
    Json(request): Json<PlanRequest>,
) -> Result<Json<PlanDto>, AppError> {
    let snapshot = state.catalog.snapshot().await?;
    let locale = query.locale(state.config.app.locale);
    let mut plan = PlanService::build(&snapshot, &request, locale)?;
    let place = chosen(&state, request.place.as_deref()).await?;
    let wish = Wish { method: request.time_method, night: request.night };
    follow_season(&state, &CatalogIndex::new(&snapshot, locale), place.as_ref(), &wish, &mut plan).await?;
    Ok(Json(plan))
}
