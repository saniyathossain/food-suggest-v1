//! Diet modes over HTTP: a brief for pickers (bootstrap), the full mode for the plan and the mode page.
use crate::app::dtos::catalog::{ConditionTagDto, SourceDto};
use crate::app::enums::{CautionBasis, DietModeKind, ModeNoteKind, ModeStance, ModeTipKind};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct DietModeBriefDto {
    pub slug: String,
    pub kind: DietModeKind,
    pub name: String,
    pub summary: String,
    /// the eating window in words ("From Maghrib to Fajr"); None for everyday eating
    pub window: Option<String>,
    /// needs the `diet_modes` tier feature; false = open to every account
    pub needs_tier: bool,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct ModeSlotDto {
    pub slug: String,
    pub name: String,
    /// "HH:MM" when fixed; None when it follows prayer times (see `moment`)
    pub time: Option<String>,
    pub moment: String,
    pub note: String,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct ModeTipDto {
    pub kind: ModeTipKind,
    pub text: String,
    pub source: Option<SourceDto>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct ModeConditionDto {
    pub condition: ConditionTagDto,
    pub stance: ModeStance,
    pub reason: String,
    pub source: Option<SourceDto>,
    /// false = no reviewed note yet: `reason` is the mode's neutral line ("ask your doctor before fasting")
    pub noted: bool,
}

/// A caution that hangs on the person and not on a condition: pregnancy, age, a medicine.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct ModeCautionDto {
    pub basis: CautionBasis,
    pub key: String,
    pub title: String,
    pub stance: ModeStance,
    pub reason: String,
    pub source: Option<SourceDto>,
    /// as in `ModeConditionDto`
    pub noted: bool,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct DietModeDto {
    #[serde(flatten)]
    #[ts(flatten)]
    pub brief: DietModeBriefDto,
    /// the mode's own meals; empty = the country's everyday meal slots
    pub slots: Vec<ModeSlotDto>,
    pub tips: Vec<ModeTipDto>,
    /// how each condition fits this mode (only the plan's conditions inside a plan)
    pub conditions: Vec<ModeConditionDto>,
    /// cautions about the person (inside a plan: only those that apply)
    pub cautions: Vec<ModeCautionDto>,
}

/// One reason to see a doctor before the fast.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastingReasonDto {
    pub title: String,
    pub reason: String,
    pub source: Option<SourceDto>,
    pub noted: bool,
}

/// A fast is near and this person should see a doctor first. Never says whether they may fast.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct FastingNoticeDto {
    /// the mode's slug, name and the Hijri year of the season
    pub mode: String,
    pub name: String,
    pub hijri_year: i16,
    /// ISO date of the first fast
    pub first_day: String,
    /// false = the day still depends on the moon
    pub confirmed: bool,
    pub days_left: i32,
    pub reasons: Vec<FastingReasonDto>,
    /// what to take along to the doctor
    pub conditions: Vec<String>,
    pub medicines: Vec<String>,
}

/// Admin: a mode note waiting for (or past) medical review, both languages.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct ModeNoteAdminDto {
    pub kind: ModeNoteKind,
    pub id: i32,
    pub mode: String,
    pub title_en: String,
    pub title_bn: String,
    pub stance: ModeStance,
    pub reason_en: String,
    pub reason_bn: String,
    pub source: Option<SourceDto>,
    pub active: bool,
    pub reviewed_on: Option<String>,
}

/// Admin: switch a mode on or off, or move it.
#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct DietModePatchDto {
    pub active: Option<bool>,
    pub sort: Option<i32>,
}

/// Admin listing row (both languages).
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct DietModeAdminDto {
    pub slug: String,
    pub kind: DietModeKind,
    pub name_en: String,
    pub name_bn: String,
    pub active: bool,
    pub sort: i32,
    pub slots: usize,
    pub tips: usize,
    pub conditions: usize,
}
