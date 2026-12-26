//! The review workflow: a rule is cited by its own source or by its condition's sources; a condition ships only when a
//! person reviewed it and no rule of it changed since. Pure functions over the catalog snapshot.
use crate::app::dtos::mode::ModeNoteAdminDto;
use crate::app::enums::ModeNoteKind;
use crate::app::models::{condition, food_rule};
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::CatalogIndex;

/// Why a condition may not ship (or be marked reviewed) yet.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Blocker {
    /// rules with no source of their own while the condition has no sources either
    Uncited(usize),
    /// rules edited, or never reviewed, since the condition was last reviewed
    Unreviewed(usize),
    /// no medical reviewer has marked the condition
    NotReviewed,
}

impl Blocker {
    pub fn message(self) -> String {
        match self {
            Self::Uncited(count) => format!("{count} rules have no source: cite one first"),
            Self::Unreviewed(count) => format!("{count} rules are not reviewed: a medical reviewer marks them first"),
            Self::NotReviewed => "a medical reviewer has to review this condition first".to_owned(),
        }
    }
}

pub fn rules_of<'snapshot>(snapshot: &'snapshot CatalogSnapshot, condition_id: i32) -> impl Iterator<Item = &'snapshot food_rule::Model> {
    snapshot.rules.iter().filter(move |rule| rule.condition_id == condition_id)
}

/// Does the condition carry sources of its own (shown under its page)?
pub fn has_sources(snapshot: &CatalogSnapshot, condition_id: i32) -> bool {
    snapshot.source_links.iter().any(|link| link.condition_id == Some(condition_id))
}

/// Rules that cite nothing: no source of their own and none on the condition.
pub fn uncited(snapshot: &CatalogSnapshot, condition_id: i32) -> usize {
    if has_sources(snapshot, condition_id) {
        return 0;
    }
    rules_of(snapshot, condition_id).filter(|rule| rule.source_id.is_none()).count()
}

pub fn unreviewed(snapshot: &CatalogSnapshot, condition_id: i32) -> usize {
    rules_of(snapshot, condition_id).filter(|rule| rule.reviewed_on.is_none()).count()
}

/// Can a reviewer mark this condition reviewed? (Every rule cited.)
pub fn can_review(snapshot: &CatalogSnapshot, item: &condition::Model) -> Result<(), Blocker> {
    match uncited(snapshot, item.id) {
        0 => Ok(()),
        count => Err(Blocker::Uncited(count)),
    }
}

/// May the condition go live? Reviewed, with every rule reviewed after its last edit.
pub fn can_ship(snapshot: &CatalogSnapshot, item: &condition::Model) -> Result<(), Blocker> {
    if item.reviewed_on.is_none() {
        return Err(Blocker::NotReviewed);
    }
    match unreviewed(snapshot, item.id) {
        0 => Ok(()),
        count => Err(Blocker::Unreviewed(count)),
    }
}

fn both(value: &serde_json::Value) -> (String, String) {
    let text = |key: &str| value.get(key).and_then(serde_json::Value::as_str).unwrap_or_default().to_owned();
    (text("en"), text("bn"))
}

/// Every diet mode note in both languages, those waiting for review first.
pub fn mode_notes(index: &CatalogIndex<'_>) -> Vec<ModeNoteAdminDto> {
    let snapshot = index.snapshot;
    let mode_of = |id: i32| snapshot.modes.iter().find(|mode| mode.id == id).map(|mode| mode.slug.clone()).unwrap_or_default();
    let from_conditions = snapshot.mode_conditions.iter().filter_map(|row| {
        let condition = snapshot.conditions.iter().find(|item| item.id == row.condition_id)?;
        let ((title_en, title_bn), (reason_en, reason_bn)) = (both(&condition.name), both(&row.reason));
        Some(ModeNoteAdminDto { kind: ModeNoteKind::Condition, id: row.id, mode: mode_of(row.mode_id), title_en, title_bn, stance: row.stance, reason_en, reason_bn, source: index.source(row.source_id), active: row.active, reviewed_on: row.reviewed_on.clone() })
    });
    let from_cautions = snapshot.mode_cautions.iter().map(|row| {
        let ((title_en, title_bn), (reason_en, reason_bn)) = (both(&row.title), both(&row.reason));
        ModeNoteAdminDto { kind: ModeNoteKind::Caution, id: row.id, mode: mode_of(row.mode_id), title_en, title_bn, stance: row.stance, reason_en, reason_bn, source: index.source(row.source_id), active: row.active, reviewed_on: row.reviewed_on.clone() }
    });
    let mut notes: Vec<ModeNoteAdminDto> = from_conditions.chain(from_cautions).collect();
    notes.sort_by_key(|note| (note.active, note.reviewed_on.is_some()));
    notes
}
