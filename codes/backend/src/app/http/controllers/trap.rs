//! What answers the addresses nobody of ours calls (services/trap.rs).
use crate::app::http::middleware::ClientAddress;
use crate::app::services::trap;
use crate::bootstrap::AppState;
use axum::extract::State;
use axum::http::{HeaderMap, Uri};
use axum::Json;
use serde_json::Value;

pub async fn show(State(state): State<AppState>, ClientAddress(address): ClientAddress, headers: HeaderMap, uri: Uri) -> Json<Value> {
    let is_browser = trap::is_browser(&headers);
    let calls = if is_browser { 1 } else { trap::note(&state.throttle, &trap::caller(&address, &headers)) };
    tracing::warn!(what = "trap.opened", path = uri.path(), is_browser, calls, address = %address);
    tokio::time::sleep(trap::wait(calls)).await;
    Json(trap::records(uri.path()))
}
