//! The API stays closed for a while to whoever called an address that only a taken-apart app gives away (services/trap.rs).
use crate::app::exceptions::AppError;
use crate::app::http::middleware::ClientAddress;
use crate::app::services::trap;
use crate::bootstrap::AppState;
use axum::extract::{Request, State};
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};

pub async fn shut_out(State(state): State<AppState>, ClientAddress(address): ClientAddress, request: Request, next: Next) -> Response {
    let caller = trap::caller(&address, request.headers());
    if trap::is_shut_out(&state.throttle, &caller) && !trap::is_browser(request.headers()) {
        return AppError::TooMany.into_response();
    }
    next.run(request).await
}
