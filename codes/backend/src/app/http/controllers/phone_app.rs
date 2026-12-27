//! The phone app: sign-in with a token instead of a cookie, the settings it starts with, its counts, and the admin's page for them.
use crate::app::dtos::account::RegisterDto;
use crate::app::dtos::app::{AppAdminDto, AppConfigDto, AppEventsDto, AppSessionDto, AppSettingsDto, AppSignInDto, PassingOnTestDto};
use crate::app::dtos::LocaleQuery;
use crate::app::enums::{ClientKind, Role};
use crate::app::exceptions::AppError;
use crate::app::http::controllers::auth::{check_sign_in, create_account, me_dto};
use crate::app::http::middleware::{AdminActor, ClientAddress};
use crate::app::models::user;
use crate::app::contracts::VisitCounts;
use crate::app::repositories::NewSession;
use crate::app::services::app_settings;
use crate::app::services::signin::device_seal;
use crate::app::support::clock::{add_days, today};
use crate::app::support::secrets::{new_token, now, token_hash};
use crate::bootstrap::AppState;
use axum::extract::{Query, State};
use axum::http::header::{CACHE_CONTROL, USER_AGENT};
use axum::http::{HeaderMap, HeaderName, StatusCode};
use axum::{Extension, Json};
use serde_json::json;

const DEVICE_HEADER: &str = "x-device-id";
/// Global Privacy Control: the browser asks that nothing is handed to others.
const PRIVACY_HEADER: &str = "sec-gpc";
type Answer<Body> = ([(HeaderName, &'static str); 1], Json<Body>);
/// Sendings of counts one address may make in a quarter of an hour (many phones can share one).
const SENDINGS: u32 = 300;
const WINDOW_SECONDS: i64 = 15 * 60;

/// The phone's own number for itself, made by the app when it was installed. Not taken when it is written oddly.
fn device_id(headers: &HeaderMap) -> Option<String> {
    let given = headers.get(DEVICE_HEADER)?.to_str().ok()?;
    ((16..=64).contains(&given.len()) && given.bytes().all(|byte| byte.is_ascii_alphanumeric() || byte == b'-')).then(|| given.to_owned())
}

async fn open_session(state: &AppState, found: &user::Model, headers: &HeaderMap, device_name: &str) -> Result<Answer<AppSessionDto>, AppError> {
    let token = new_token();
    let seconds = state.config.auth.session_days.max(1) * 86_400;
    let agent = headers.get(USER_AGENT).and_then(|value| value.to_str().ok()).unwrap_or_default();
    let session = NewSession { user_id: found.id, token_hash: token_hash(&token), kind: ClientKind::App, seconds, agent, device_id: device_id(headers), device_name: device_name.trim() };
    state.accounts.start_session(session).await?;
    let snapshot = state.catalog.snapshot().await?;
    let seal = device_seal(state.config.auth.app_key, found.id);
    Ok(([(CACHE_CONTROL, "no-store")], Json(AppSessionDto { token, expires_at: now() + seconds, seal, me: me_dto(state, &snapshot, found) })))
}

pub async fn sign_in(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, Json(input): Json<AppSignInDto>) -> Result<Answer<AppSessionDto>, AppError> {
    let found = check_sign_in(&state, &address, &input.email, &input.password, input.seal.as_deref()).await?;
    open_session(&state, &found, &headers, &input.device_name).await
}

pub async fn register(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, Json(input): Json<RegisterDto>) -> Result<(StatusCode, Answer<AppSessionDto>), AppError> {
    let created = create_account(&state, &address, &input).await?;
    Ok((StatusCode::CREATED, open_session(&state, &created, &headers, "").await?))
}

pub async fn config(State(state): State<AppState>, Query(query): Query<LocaleQuery>) -> Result<Answer<AppConfigDto>, AppError> {
    let settings = state.phone_app.settings().await?;
    Ok(([(CACHE_CONTROL, "public, max-age=60")], Json(app_settings::told(settings, state.passing_on.service(), query.locale(state.config.app.locale)))))
}

/// Counts only: no account, no device and no address is kept with them. Website and app both send here.
pub async fn events(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, Json(input): Json<AppEventsDto>) -> Result<StatusCode, AppError> {
    app_settings::check_events(&input.events)?;
    if !state.throttle.take(&format!("app-events/{address}"), SENDINGS, WINDOW_SECONDS) {
        return Err(AppError::TooMany);
    }
    let settings = state.phone_app.settings().await?;
    let lines = app_settings::counted_lines(&settings, &input.events);
    if lines.is_empty() {
        return Ok(StatusCode::NO_CONTENT);
    }
    state.phone_app.count(&today(), input.platform, &app_settings::counted_version(&settings, &input.version), &lines).await?;
    let asks_privacy = headers.get(PRIVACY_HEADER).is_some_and(|value| value == "1");
    if let Some(visit) = app_settings::visit_to_pass(input.visit.as_deref(), asks_privacy) {
        state.passing_on.take(VisitCounts { visit: visit.to_owned(), platform: input.platform, lines });
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn admin_show(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<AppAdminDto>, AppError> {
    actor.require(Role::Admin)?;
    let since = add_days(&today(), -29).unwrap_or_default();
    let (settings, counts, days) = tokio::try_join!(state.phone_app.settings(), state.phone_app.counts_since(&since), state.phone_app.pages_by_day(&since))?;
    Ok(Json(AppAdminDto { settings, counts, days, passing_on: state.passing_on.told() }))
}

/// The admin's test: one event to the other service, and what it said.
pub async fn admin_try_passing_on(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<PassingOnTestDto>, AppError> {
    actor.require(Role::Admin)?;
    let said = state.passing_on.check().await;
    Ok(Json(PassingOnTestDto { is_good: said.is_ok(), answer: said.unwrap_or_else(|why| why) }))
}

pub async fn admin_save(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Json(input): Json<AppSettingsDto>) -> Result<Json<AppSettingsDto>, AppError> {
    actor.require(Role::Admin)?;
    app_settings::check(&input)?;
    let before = state.phone_app.settings().await?;
    if before != input {
        state.phone_app.save(&input).await?;
        state.accounts.audit(actor.user_id, "app.settings", "phone app", json!({ "before": before, "after": input })).await;
    }
    Ok(Json(input))
}

#[cfg(test)]
mod tests {
    use super::device_id;
    use axum::http::HeaderMap;

    #[test]
    fn an_odd_device_number_is_not_taken() {
        let of = |value: &str| {
            let mut headers = HeaderMap::new();
            headers.insert("x-device-id", value.parse().expect("header"));
            device_id(&headers)
        };
        assert!(of("5f0c2f52-6a3e-4a55-9a51-2f4f7a1f0c11").is_some());
        assert!(of("short").is_none());
        assert!(of("5f0c2f52-6a3e-4a55';drop").is_none());
        assert!(device_id(&HeaderMap::new()).is_none());
    }
}
