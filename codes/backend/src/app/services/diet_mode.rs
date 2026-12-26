//! Diet modes from the snapshot: the brief list for pickers, and a mode with its meals, tips and how it fits a person.
//! A note is shown only while it is active (a medical reviewer makes it so). A condition or caution without one gets the
//! mode's neutral line, so a missing note never reads as "this is fine".
use crate::app::dtos::mode::{DietModeBriefDto, DietModeDto, ModeCautionDto, ModeConditionDto, ModeSlotDto, ModeTipDto};
use crate::app::enums::{AgeGroup, CautionBasis, ModeStance, Pregnancy};
use crate::app::models::{condition, diet_mode, diet_mode_caution};
use crate::app::services::CatalogIndex;
use sea_orm::ActiveEnum;

/// What a mode has to know about a person.
#[derive(Debug, Clone, Copy)]
pub struct Facts<'person> {
    pub condition_ids: &'person [i32],
    pub pregnancy: Pregnancy,
    /// None = the year of birth is not known
    pub age_group: Option<AgeGroup>,
    pub generic_ids: &'person [i32],
}

pub fn brief(index: &CatalogIndex<'_>, mode: &diet_mode::Model) -> DietModeBriefDto {
    DietModeBriefDto {
        slug: mode.slug.clone(),
        kind: mode.kind,
        name: index.text(&mode.name),
        summary: index.text(&mode.summary),
        window: mode.window_text.as_ref().map(|text| index.text(text)),
        needs_tier: mode.kind.needs_tier(),
    }
}

/// Active modes in their admin order.
pub fn active(index: &CatalogIndex<'_>) -> Vec<DietModeBriefDto> {
    index.snapshot.modes.iter().filter(|mode| mode.active).map(|mode| brief(index, mode)).collect()
}

pub fn find<'snapshot>(index: &CatalogIndex<'snapshot>, slug: &str) -> Option<&'snapshot diet_mode::Model> {
    index.snapshot.modes.iter().find(|mode| mode.active && mode.slug == slug)
}

/// Is this true of the person: pregnant, of an age, on a medicine?
pub fn matches(index: &CatalogIndex<'_>, basis: CautionBasis, key: &str, facts: &Facts<'_>) -> bool {
    match basis {
        CautionBasis::Pregnancy => key == facts.pregnancy.to_value(),
        CautionBasis::AgeGroup => facts.age_group.is_some_and(|group| key == group.to_value()),
        CautionBasis::Generic => index.snapshot.generics.iter().any(|item| item.slug == key && facts.generic_ids.contains(&item.id)),
    }
}

fn condition_note(index: &CatalogIndex<'_>, mode: &diet_mode::Model, item: &condition::Model) -> Option<ModeConditionDto> {
    let row = index.snapshot.mode_conditions.iter().find(|row| row.active && row.mode_id == mode.id && row.condition_id == item.id);
    if let Some(row) = row {
        return Some(ModeConditionDto { condition: index.tag(item), stance: row.stance, reason: index.text(&row.reason), source: index.source(row.source_id), noted: true });
    }
    let unsure = mode.unsure_note.as_ref()?;
    Some(ModeConditionDto { condition: index.tag(item), stance: ModeStance::DoctorFirst, reason: index.text(unsure), source: None, noted: false })
}

fn caution_note(index: &CatalogIndex<'_>, mode: &diet_mode::Model, row: &diet_mode_caution::Model) -> Option<ModeCautionDto> {
    let (stance, reason, source) = if row.active {
        (row.stance, index.text(&row.reason), index.source(row.source_id))
    } else {
        (ModeStance::DoctorFirst, index.text(mode.unsure_note.as_ref()?), None)
    };
    Some(ModeCautionDto { basis: row.basis, key: row.key.clone(), title: index.text(&row.title), stance, reason, source, noted: row.active })
}

/// How a mode fits each of the person's conditions (None = every active condition).
pub fn conditions(index: &CatalogIndex<'_>, mode: &diet_mode::Model, person: Option<&Facts<'_>>) -> Vec<ModeConditionDto> {
    match person {
        Some(facts) => facts.condition_ids.iter().filter_map(|id| index.condition(*id)).filter_map(|item| condition_note(index, mode, item)).collect(),
        None => index.snapshot.conditions.iter().filter(|item| item.active).filter_map(|item| condition_note(index, mode, item)).collect(),
    }
}

/// The mode's cautions that apply to the person (None = every caution).
pub fn cautions(index: &CatalogIndex<'_>, mode: &diet_mode::Model, person: Option<&Facts<'_>>) -> Vec<ModeCautionDto> {
    index
        .snapshot
        .mode_cautions
        .iter()
        .filter(|row| row.mode_id == mode.id && person.is_none_or(|facts| matches(index, row.basis, &row.key, facts)))
        .filter_map(|row| caution_note(index, mode, row))
        .collect()
}

/// The full mode. `person` limits the notes to what applies to them (None = all of them).
pub fn detail(index: &CatalogIndex<'_>, mode: &diet_mode::Model, person: Option<&Facts<'_>>) -> DietModeDto {
    let snapshot = index.snapshot;
    DietModeDto {
        brief: brief(index, mode),
        slots: snapshot
            .mode_slots
            .iter()
            .filter(|slot| slot.mode_id == mode.id)
            .map(|slot| ModeSlotDto {
                slug: slot.slug.clone(),
                name: index.text(&slot.name),
                time: slot.time_hint.clone(),
                moment: index.text(&slot.moment),
                note: index.text(&slot.note),
            })
            .collect(),
        tips: snapshot
            .mode_tips
            .iter()
            .filter(|tip| tip.mode_id == mode.id)
            .map(|tip| ModeTipDto { kind: tip.kind, text: index.text(&tip.text), source: index.source(tip.source_id) })
            .collect(),
        conditions: conditions(index, mode, person),
        cautions: cautions(index, mode, person),
    }
}
