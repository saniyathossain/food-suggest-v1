//! Admin: the notes that say how a diet mode fits a condition, a pregnancy, an age or a medicine, and their medical review.
use crate::app::dtos::admin::ReviewDto;
use crate::app::dtos::mode::ModeNoteAdminDto;
use crate::app::enums::{Locale, ModeNoteKind};
use crate::app::exceptions::AppError;
use crate::app::http::middleware::AdminActor;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::{review, CatalogIndex};
use crate::app::support::clock::today;
use crate::bootstrap::AppState;
use axum::extract::{Path, State};
use axum::{Extension, Json};
use serde_json::json;

fn find(snapshot: &CatalogSnapshot, kind: ModeNoteKind, id: i32) -> Option<ModeNoteAdminDto> {
    review::mode_notes(&CatalogIndex::new(snapshot, Locale::En)).into_iter().find(|note| note.kind == kind && note.id == id)
}

/// Every note, the ones waiting for review first.
pub async fn notes(State(state): State<AppState>, Extension(actor): Extension<AdminActor>) -> Result<Json<Vec<ModeNoteAdminDto>>, AppError> {
    actor.require_reviewer()?;
    let snapshot = state.catalog.snapshot().await?;
    Ok(Json(review::mode_notes(&CatalogIndex::new(&snapshot, Locale::En))))
}

/// A medical reviewer marks a note reviewed and so visible. It must cite a source; needs a named account, never the shared admin token.
pub async fn review_note(State(state): State<AppState>, Extension(actor): Extension<AdminActor>, Path((kind, id)): Path<(ModeNoteKind, i32)>) -> Result<Json<ReviewDto>, AppError> {
    actor.require_reviewer()?;
    let reviewer = actor.user_id.ok_or_else(|| AppError::field("reviewer", "sign in with your own account to review"))?;
    let snapshot = state.catalog.snapshot().await?;
    let note = find(&snapshot, kind, id).ok_or(AppError::NotFound("note"))?;
    if note.source.is_none() {
        return Err(AppError::field("note", "this note has no source: cite one first"));
    }
    let on = today();
    state.catalog.review_mode_note(kind, id, reviewer, &on).await?;
    state.accounts.audit(Some(reviewer), "mode_note.reviewed", &note.title_en, json!({ "kind": kind, "id": id, "mode": note.mode })).await;
    Ok(Json(ReviewDto { subject: note.title_en, rules_marked: 1, reviewed_on: on }))
}
