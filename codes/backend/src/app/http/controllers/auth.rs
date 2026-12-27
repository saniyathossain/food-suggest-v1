//! Sign up, sign in, sign out, who am I, and password reset by email. Passwords: 8-128 characters, Argon2id. Sign-in
//! tries are limited per device or address (services/signin.rs). Unknown emails get the same answers as known ones.
use crate::app::dtos::account::{ForgotDto, LoginDto, MeDto, RegisterDto, ResetDto};
use crate::app::enums::{ClientKind, Locale};
use crate::app::exceptions::AppError;
use crate::app::http::middleware::session::{bearer_token, cookie, cookie_token, COOKIE_NAME, DEVICE_COOKIE};
use crate::app::http::middleware::{ClientAddress, MaybeViewer};
use crate::app::models::user;
use crate::app::repositories::NewSession;
use crate::app::services::signin::{device_seal, SignInTry, WINDOW_SECONDS};
use crate::app::services::{entitlements, CatalogIndex};
use crate::app::support::secrets::{hash_aside, new_token, token_hash, verify_aside};
use crate::bootstrap::AppState;
use axum::extract::{Request, State};
use axum::http::header::{SET_COOKIE, USER_AGENT};
use axum::http::{HeaderMap, HeaderName, HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::Json;

const DEVICE_TTL_SECONDS: i64 = 180 * 86_400;
const RESET_TTL_SECONDS: i64 = 60 * 60;
/// New accounts one address may ask for in a quarter of an hour (a whole office or a mobile network can share one).
const SIGN_UPS: u32 = 40;
/// Reset links in the same time: by one address, and to one mailbox, so nobody can fill somebody's inbox or keep killing their link.
const FORGOTTEN: u32 = 20;
const FORGOTTEN_PER_EMAIL: u32 = 3;

fn valid_email(email: &str) -> bool {
    let email = email.trim();
    let Some((local, domain)) = email.split_once('@') else { return false };
    (3..=254).contains(&email.len()) && !local.is_empty() && domain.contains('.') && !domain.starts_with('.') && !domain.ends_with('.') && !email.contains(char::is_whitespace)
}

fn check_password(password: &str) -> Result<(), AppError> {
    if !(8..=128).contains(&password.chars().count()) {
        return Err(AppError::field("password", "use 8 to 128 characters"));
    }
    Ok(())
}

fn set_cookie(state: &AppState, name: &str, value: &str, max_age: i64) -> HeaderValue {
    let secure = if state.config.auth.cookie_secure { "; Secure" } else { "" };
    HeaderValue::from_str(&format!("{name}={value}; Path=/; HttpOnly; SameSite=Lax; Max-Age={max_age}{secure}")).unwrap_or_else(|_| HeaderValue::from_static(""))
}

pub fn me_dto(state: &AppState, snapshot: &crate::app::repositories::CatalogSnapshot, found: &user::Model) -> MeDto {
    let index = CatalogIndex::new(snapshot, Locale::parse(Some(&found.locale), state.config.app.locale));
    MeDto { id: found.id, email: found.email.clone(), name: found.name.clone(), role: found.role, locale: found.locale.clone(), tier: entitlements::current_tier(&index, crate::app::services::billing::effective_tier(found)), tier_expires_on: found.tier_expires_on.clone() }
}

async fn sign_in(state: &AppState, found: &user::Model, headers: &HeaderMap) -> Result<Response, AppError> {
    let token = new_token();
    let ttl = state.config.auth.session_days.max(1) * 86_400;
    let agent = headers.get(USER_AGENT).and_then(|value| value.to_str().ok()).unwrap_or_default();
    let session = NewSession { user_id: found.id, token_hash: token_hash(&token), kind: ClientKind::Web, seconds: ttl, agent, device_id: None, device_name: "" };
    state.accounts.start_session(session).await?;
    let snapshot = state.catalog.snapshot().await?;
    let mut response = Json(me_dto(state, &snapshot, found)).into_response();
    response.headers_mut().insert(SET_COOKIE, set_cookie(state, COOKIE_NAME, &token, ttl));
    if let Some(seal) = device_seal(state.config.auth.app_key, found.id) {
        response.headers_mut().append(SET_COOKIE, set_cookie(state, DEVICE_COOKIE, &seal, DEVICE_TTL_SECONDS));
    }
    Ok(response)
}

/// Checks what a new member wrote and opens the account; signing in is the caller's.
pub async fn create_account(state: &AppState, address: &str, input: &RegisterDto) -> Result<user::Model, AppError> {
    if !valid_email(&input.email) {
        return Err(AppError::field("email", "enter a valid email"));
    }
    check_password(&input.password)?;
    let name = input.name.trim();
    if name.is_empty() || name.chars().count() > 120 {
        return Err(AppError::field("name", "enter your name"));
    }
    if !state.throttle.take(&format!("sign-up/{address}"), SIGN_UPS, WINDOW_SECONDS) {
        return Err(AppError::TooMany);
    }
    let taken = || AppError::field("email", "an account with this email exists; sign in instead");
    if state.accounts.by_email(&input.email).await?.is_some() {
        return Err(taken());
    }
    let locale = if input.locale.as_deref() == Some("bn") { "bn" } else { "en" };
    let hash = hash_aside(&input.password).await.ok_or_else(|| AppError::Internal("hash failed".to_owned()))?;
    let created = state.accounts.create(&input.email, hash, name, locale).await?.ok_or_else(taken)?;
    tracing::info!(what = "auth.registered", user = created.id);
    Ok(created)
}

pub async fn register(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, Json(input): Json<RegisterDto>) -> Result<Response, AppError> {
    let created = create_account(&state, &address, &input).await?;
    let mut response = sign_in(&state, &created, &headers).await?;
    *response.status_mut() = StatusCode::CREATED;
    Ok(response)
}

/// The account behind an email and its password, counting the tries; the same for a browser and the phone app.
pub async fn check_sign_in(state: &AppState, address: &str, email: &str, password: &str, seal: Option<&str>) -> Result<user::Model, AppError> {
    let email = email.trim().to_lowercase();
    let found = state.accounts.by_email(&email).await?.filter(|user| user.active);
    let attempt = SignInTry { email: &email, address, seal, user_id: found.as_ref().map(|user| user.id) };
    if !attempt.take(&state.throttle, state.config.auth.app_key) {
        return Err(AppError::TooMany);
    }
    // the same answer, and an Argon2 run either way, whether or not the email exists
    let ok = verify_aside(password, found.as_ref().map(|user| user.password_hash.as_str())).await;
    if ok {
        attempt.clear(&state.throttle, state.config.auth.app_key);
    }
    found.filter(|_| ok).ok_or_else(|| AppError::field("email", "email or password is not right"))
}

pub async fn login(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, Json(input): Json<LoginDto>) -> Result<Response, AppError> {
    let user = check_sign_in(&state, &address, &input.email, &input.password, cookie(&headers, DEVICE_COOKIE).as_deref()).await?;
    sign_in(&state, &user, &headers).await
}

/// Takes the session cookie off the browser.
pub fn forget_cookie(state: &AppState) -> [(HeaderName, HeaderValue); 1] {
    [(SET_COOKIE, set_cookie(state, COOKIE_NAME, "", 0))]
}

pub async fn logout(State(state): State<AppState>, request: Request) -> Result<Response, AppError> {
    let (parts, _) = request.into_parts();
    for token in [bearer_token(&parts), cookie_token(&parts)].into_iter().flatten() {
        state.accounts.end_session(&token_hash(&token)).await?;
    }
    Ok((StatusCode::NO_CONTENT, forget_cookie(&state)).into_response())
}

/// Who is signed in, or null (200 either way, so a signed-out page does not log an error).
pub async fn me(State(state): State<AppState>, MaybeViewer(found): MaybeViewer) -> Result<Json<Option<MeDto>>, AppError> {
    let Some(found) = found else { return Ok(Json(None)) };
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(Some(me_dto(&state, &snapshot, &found))))
}

/// 204 whether or not the email exists. A live account gets a one-hour, one-time link by mail, sent after the answer so the time it
/// takes says nothing. 503 for everybody while no mail account is set up.
pub async fn forgot(State(state): State<AppState>, ClientAddress(address): ClientAddress, Json(input): Json<ForgotDto>) -> Result<StatusCode, AppError> {
    if !state.mailer.delivers() {
        return Err(AppError::NoMail);
    }
    if !state.throttle.take(&format!("forgot-from/{address}"), FORGOTTEN, WINDOW_SECONDS) {
        return Err(AppError::TooMany);
    }
    // one mailbox has had enough: the same answer, and no mail
    if !state.throttle.take(&format!("forgot/{}", input.email.trim().to_lowercase()), FORGOTTEN_PER_EMAIL, WINDOW_SECONDS) {
        return Ok(StatusCode::NO_CONTENT);
    }
    if let Some(found) = state.accounts.by_email(&input.email).await?.filter(|user| user.active) {
        tokio::spawn(async move {
            if let Err(error) = send_reset(&state, &found).await {
                tracing::error!(what = "mail.failed", user = found.id, why = %error);
            }
        });
    }
    Ok(StatusCode::NO_CONTENT)
}

/// A fresh one-hour, one-time reset link for an account.
pub async fn reset_link(state: &AppState, user_id: i32) -> Result<String, AppError> {
    let token = new_token();
    state.accounts.create_reset(user_id, token_hash(&token), RESET_TTL_SECONDS).await?;
    Ok(format!("{}/reset?token={token}", state.config.app.url))
}

async fn send_reset(state: &AppState, found: &user::Model) -> Result<(), AppError> {
    let link = reset_link(state, found.id).await?;
    let (subject, body) = if found.locale == "bn" {
        ("পথ্যর পাসওয়ার্ড বদলান", format!("এক ঘণ্টার মধ্যে এই লিংকে গিয়ে নতুন পাসওয়ার্ড দিন: {link}\nআপনি না চেয়ে থাকলে এই ইমেইল বাদ দিন।"))
    } else {
        ("Reset your Pathya password", format!("Reset your Pathya password within an hour: {link}\nIf you did not ask for this, ignore this email."))
    };
    state.mailer.send(&found.email, subject, &body).await
}

pub async fn reset(State(state): State<AppState>, Json(input): Json<ResetDto>) -> Result<StatusCode, AppError> {
    check_password(&input.password)?;
    let user_id = state.accounts.consume_reset(&token_hash(input.token.trim())).await?.ok_or_else(|| AppError::field("token", "this link has expired; ask for a new one"))?;
    let hash = hash_aside(&input.password).await.ok_or_else(|| AppError::Internal("hash failed".to_owned()))?;
    state.accounts.set_password(user_id, hash).await?;
    state.accounts.end_all_sessions(user_id).await?;
    tracing::info!(what = "auth.password_reset", user = user_id);
    Ok(StatusCode::NO_CONTENT)
}

#[cfg(test)]
mod tests {
    use super::valid_email;

    #[test]
    fn emails_are_checked_roughly() {
        assert!(valid_email("a@b.co"));
        assert!(!valid_email("no-at.example"));
        assert!(!valid_email("a@b"));
        assert!(!valid_email("a b@c.com"));
    }
}
