use crate::app::dtos::plan::{PlanDto, PlanRequest};
use crate::app::dtos::LocaleQuery;
use crate::app::exceptions::AppError;
use crate::app::http::controllers::fasting::follow_season;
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
    follow_season(&state, &CatalogIndex::new(&snapshot, locale), request.district.as_deref(), &mut plan).await?;
    Ok(Json(plan))
}
