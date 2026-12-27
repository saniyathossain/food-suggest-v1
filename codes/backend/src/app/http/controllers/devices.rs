//! A person's own account: where it is signed in, and deleting it.
use crate::app::dtos::app::{DeleteAccountDto, DeviceDto};
use crate::app::enums::Role;
use crate::app::exceptions::AppError;
use crate::app::http::controllers::auth::forget_cookie;
use crate::app::http::middleware::{ClientAddress, SignedIn};
use crate::app::support::agent::agent_words;
use crate::app::support::secrets::verify_aside;
use crate::bootstrap::AppState;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::Json;
use serde_json::json;

const TRIES: u32 = 5;
const WINDOW_SECONDS: i64 = 15 * 60;

pub async fn list(State(state): State<AppState>, SignedIn { user, session_id }: SignedIn) -> Result<Json<Vec<DeviceDto>>, AppError> {
    let rows = state.accounts.sessions(user.id).await?;
    let devices = rows.into_iter().map(|row| DeviceDto {
        id: row.id,
        kind: row.kind,
        name: if row.device_name.is_empty() { agent_words(&row.user_agent) } else { row.device_name },
        last_seen_on: row.last_seen_on,
        is_this: row.id == session_id,
    });
    Ok(Json(devices.collect()))
}

/// Signs one other device out.
pub async fn end_one(State(state): State<AppState>, SignedIn { user, .. }: SignedIn, Path(id): Path<i64>) -> Result<StatusCode, AppError> {
    if state.accounts.end_sessions(user.id, Some(id), None).await? == 0 {
        return Err(AppError::NotFound("device"));
    }
    Ok(StatusCode::NO_CONTENT)
}

/// Signs out everywhere but here.
pub async fn end_others(State(state): State<AppState>, SignedIn { user, session_id }: SignedIn) -> Result<StatusCode, AppError> {
    state.accounts.end_sessions(user.id, None, Some(session_id)).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// Deletes the account and everything of the person in it, at once and for good. Asks for the password again: a phone left open on a table is
/// not enough. What was paid stays in the books without a name.
pub async fn delete_account(State(state): State<AppState>, ClientAddress(address): ClientAddress, SignedIn { user, .. }: SignedIn, Json(input): Json<DeleteAccountDto>) -> Result<Response, AppError> {
    if !state.throttle.take(&format!("delete/{}/{address}", user.id), TRIES, WINDOW_SECONDS) {
        return Err(AppError::TooMany);
    }
    if !verify_aside(&input.password, Some(&user.password_hash)).await {
        return Err(AppError::field("password", "the password is not right"));
    }
    if user.role == Role::SuperAdmin && state.accounts.count_super_admins().await? <= 1 {
        return Err(AppError::field("password", "you are the only super admin: give somebody else that role first"));
    }
    let payments = state.accounts.delete(&user).await?;
    state.accounts.audit(None, "account.deleted", &format!("account:{}", user.id), json!({ "payments_kept": payments })).await;
    tracing::info!(what = "account.deleted", user = user.id);
    Ok((StatusCode::NO_CONTENT, forget_cookie(&state)).into_response())
}
