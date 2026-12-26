//! Before a fast: tells a person who should see a doctor first, while there is still time to. It names the reasons and what
//! to take along; it never says whether somebody may fast, and never touches a medicine or a dose.
use crate::app::dtos::mode::{FastingNoticeDto, FastingReasonDto};
use crate::app::enums::{CautionBasis, ModeStance, SeasonStatus};
use crate::app::models::{diet_mode, fast_season};
use crate::app::services::diet_mode::{self as modes, Facts};
use crate::app::services::fast_place::moon;
use crate::app::services::CatalogIndex;
use crate::app::support::clock::days_between;

/// The notice starts this long before the first fast: a doctor's visit is advised six to eight weeks ahead.
const NOTICE_DAYS: i32 = 60;

/// The next season of an active mode in a country that starts after `today` and is close enough to speak of.
fn upcoming<'snapshot>(index: &CatalogIndex<'snapshot>, country: &str, today: &str) -> Option<(&'snapshot diet_mode::Model, &'snapshot fast_season::Model, i32)> {
    let moon = moon(index, country);
    index
        .snapshot
        .fast_seasons
        .iter()
        .filter(|season| season.country_code == moon.country)
        .filter_map(|season| {
            let mode = index.snapshot.modes.iter().find(|mode| mode.active && mode.id == season.mode_id)?;
            let left = i32::try_from(days_between(today, &season.first_day)?).ok()?;
            (1..=NOTICE_DAYS).contains(&left).then_some((mode, season, left))
        })
        .min_by_key(|(_, _, left)| *left)
}

fn reasons(index: &CatalogIndex<'_>, mode: &diet_mode::Model, facts: &Facts<'_>) -> Vec<FastingReasonDto> {
    let from_conditions = modes::conditions(index, mode, Some(facts))
        .into_iter()
        .filter(|item| item.stance == ModeStance::DoctorFirst)
        .map(|item| FastingReasonDto { title: item.condition.name, reason: item.reason, source: item.source, noted: item.noted });
    let from_cautions = modes::cautions(index, mode, Some(facts))
        .into_iter()
        .filter(|item| item.stance == ModeStance::DoctorFirst)
        .map(|item| FastingReasonDto { title: item.title, reason: item.reason, source: item.source, noted: item.noted });
    from_conditions.chain(from_cautions).collect()
}

/// Why this person should see a doctor before any fast, whatever the season (the reviewed notes are the ones for Ramadan).
pub fn doctor_first(index: &CatalogIndex<'_>, facts: &Facts<'_>) -> Vec<FastingReasonDto> {
    let mode = index.snapshot.fast_seasons.iter().find_map(|season| index.snapshot.modes.iter().find(|mode| mode.active && mode.id == season.mode_id));
    mode.map(|mode| reasons(index, mode, facts)).unwrap_or_default()
}

/// What the person has, for the doctor's list: their conditions, and a pregnancy or breastfeeding.
fn health_list(index: &CatalogIndex<'_>, mode: &diet_mode::Model, facts: &Facts<'_>) -> Vec<String> {
    let conditions = facts.condition_ids.iter().filter_map(|id| index.condition(*id)).map(|item| index.text(&item.name));
    let pregnancy = modes::cautions(index, mode, Some(facts)).into_iter().filter(|item| item.basis == CautionBasis::Pregnancy).map(|item| item.title);
    conditions.chain(pregnancy).collect()
}

/// `medicines` are the names of what the person takes now, for the list they carry to the doctor.
pub fn notice(index: &CatalogIndex<'_>, country: &str, facts: &Facts<'_>, medicines: Vec<String>, today: &str) -> Option<FastingNoticeDto> {
    let (mode, season, days_left) = upcoming(index, country, today)?;
    let reasons = reasons(index, mode, facts);
    if reasons.is_empty() {
        return None;
    }
    Some(FastingNoticeDto {
        mode: mode.slug.clone(),
        name: index.text(&mode.name),
        hijri_year: season.hijri_year,
        first_day: season.first_day.clone(),
        confirmed: moon(index, country).is_own && season.status == SeasonStatus::Confirmed,
        days_left,
        reasons,
        conditions: health_list(index, mode, facts),
        medicines,
    })
}
