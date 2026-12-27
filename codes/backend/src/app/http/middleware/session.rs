//! Who is signed in: the browser's `pathya_session` cookie (HttpOnly, SameSite=Lax) or the phone app's bearer token -> SHA-256 -> a live
//! session of that kind -> the user.
//! `Viewer` rejects with 401 when nobody is signed in; `MaybeViewer` lets public pages read it when present.
use crate::app::enums::ClientKind;
use crate::app::exceptions::AppError;
use crate::app::models::user;
use crate::app::support::secrets::token_hash;
use crate::bootstrap::AppState;
use axum::extract::FromRequestParts;
use axum::http::header::{AUTHORIZATION, COOKIE};
use axum::http::request::Parts;
use axum::http::HeaderMap;

pub const COOKIE_NAME: &str = "pathya_session";

/// Set after a good sign-in and kept through sign-out: this device has been in before (services/signin.rs).
pub const DEVICE_COOKIE: &str = "pathya_device";

pub fn cookie(headers: &HeaderMap, wanted: &str) -> Option<String> {
    headers
        .get_all(COOKIE)
        .iter()
        .filter_map(|value| value.to_str().ok())
        .flat_map(|header| header.split(';'))
        .filter_map(|pair| pair.trim().split_once('='))
        .find(|(name, _)| *name == wanted)
        .map(|(_, value)| value.to_owned())
}

fn is_token(value: &str) -> bool {
    value.len() == 64 && value.bytes().all(|byte| byte.is_ascii_hexdigit())
}

pub fn cookie_token(parts: &Parts) -> Option<String> {
    cookie(&parts.headers, COOKIE_NAME).filter(|value| is_token(value))
}

/// The phone app's token.
pub fn bearer_token(parts: &Parts) -> Option<String> {
    let given = parts.headers.get(AUTHORIZATION)?.to_str().ok()?.strip_prefix("Bearer ")?;
    is_token(given).then(|| given.to_owned())
}

/// The account behind a request, with the number of its session. A token is only good in the place it was made for: an app token in a cookie
/// or a cookie's token as a bearer opens nothing.
async fn find(parts: &Parts, state: &AppState) -> Result<Option<(user::Model, i64)>, AppError> {
    for (token, kind) in [(bearer_token(parts), ClientKind::App), (cookie_token(parts), ClientKind::Web)] {
        let Some(token) = token else { continue };
        if let Some(found) = state.accounts.session_user(&token_hash(&token), kind).await? {
            return Ok(Some(found));
        }
    }
    Ok(None)
}

/// The signed-in user and the session they came by (401 otherwise).
pub struct SignedIn {
    pub user: user::Model,
    pub session_id: i64,
}

impl FromRequestParts<AppState> for SignedIn {
    type Rejection = AppError;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Self::Rejection> {
        let (user, session_id) = find(parts, state).await?.ok_or(AppError::Unauthorized)?;
        Ok(Self { user, session_id })
    }
}

/// The signed-in user (401 otherwise).
pub struct Viewer(pub user::Model);

impl FromRequestParts<AppState> for Viewer {
    type Rejection = AppError;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Self::Rejection> {
        SignedIn::from_request_parts(parts, state).await.map(|found| Self(found.user))
    }
}

/// Signed-in user if any (never rejects).
pub struct MaybeViewer(pub Option<user::Model>);

impl FromRequestParts<AppState> for MaybeViewer {
    type Rejection = AppError;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Self::Rejection> {
        Ok(Self(find(parts, state).await?.map(|(user, _)| user)))
    }
}
