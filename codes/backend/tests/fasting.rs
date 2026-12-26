//! Ramadan for everyone, and who hears "see your doctor first" (no database).
use food_api::app::enums::{CautionBasis, DietModeKind, FeatureKey, Gender, Locale, ModeStance, Pregnancy, SeasonStatus};
use food_api::app::models::{condition, country, diet_mode, diet_mode_caution, diet_mode_condition, fast_season, food_category, medicine_generic, profile, profile_condition, profile_medicine, source, tier, tier_feature};
use food_api::app::repositories::{CatalogSnapshot, FullProfile};
use food_api::app::services::diet_mode::Facts;
use food_api::app::services::entitlements::Entitlements;
use food_api::app::services::{fasting, personal, review, CatalogIndex};
use serde_json::{from_value, json, Value};

const DIABETES: i32 = 1;
const GOUT: i32 = 2;
const MIGRAINE: i32 = 3;
const RAMADAN: i32 = 2;
const TODAY: &str = "2026-12-26";

fn text(en: &str) -> Value {
    json!({ "en": en, "bn": format!("{en}-bn") })
}

fn mode(id: i32, slug: &str, kind: DietModeKind, unsure: Option<&str>) -> diet_mode::Model {
    diet_mode::Model { id, slug: slug.to_owned(), kind, name: text(slug), summary: text(""), window_text: None, unsure_note: unsure.map(text), active: true, sort: id }
}

fn caution(id: i32, basis: CautionBasis, key: &str, active: bool) -> diet_mode_caution::Model {
    diet_mode_caution::Model { id, mode_id: RAMADAN, basis, key: key.to_owned(), title: text(key), stance: ModeStance::DoctorFirst, reason: text("reviewed words"), source_id: Some(1), active, reviewed_by: None, reviewed_on: None }
}

fn note(id: i32, condition_id: i32, stance: ModeStance, active: bool) -> diet_mode_condition::Model {
    diet_mode_condition::Model { id, mode_id: RAMADAN, condition_id, stance, reason: text("reviewed words"), source_id: Some(1), active, reviewed_by: None, reviewed_on: None }
}

fn snapshot() -> CatalogSnapshot {
    let named = |id: i32, slug: &str| condition::Model { id, slug: slug.to_owned(), name: text(slug), summary: text(""), icon: String::new(), color: String::new(), media_id: None, active: true, sort: id, reviewed_by: None, reviewed_on: None };
    CatalogSnapshot {
        countries: vec![country::Model { id: 1, code: "BD".to_owned(), name: text("Bangladesh"), active: true, sort: 0, time_method: None, moon: "BD".to_owned() }],
        conditions: vec![named(DIABETES, "diabetes"), named(GOUT, "gout"), named(MIGRAINE, "migraine")],
        categories: vec![food_category::Model { id: 1, slug: "drinks".to_owned(), name: text("Drinks"), sort: 0, media_id: None }],
        sources: vec![from_value::<source::Model>(json!({ "id": 1, "key": "who", "title": text("Guide"), "publisher": "WHO", "url": null, "year": null, "kind": "guideline" })).expect("source")],
        modes: vec![mode(1, "everyday", DietModeKind::General, None), mode(RAMADAN, "ramadan", DietModeKind::ReligiousFast, Some("Ask your doctor")), mode(3, "intermittent-16-8", DietModeKind::TimeRestricted, None)],
        // diabetes is reviewed, gout is only a draft, migraine is a reviewed "take care"
        mode_conditions: vec![note(1, DIABETES, ModeStance::DoctorFirst, true), note(2, GOUT, ModeStance::Caution, false), note(3, MIGRAINE, ModeStance::Caution, true)],
        mode_cautions: vec![caution(1, CautionBasis::Pregnancy, "pregnant", false), caution(2, CautionBasis::Generic, "insulin", true), caution(3, CautionBasis::AgeGroup, "senior", true)],
        fast_seasons: vec![fast_season::Model { id: 1, mode_id: RAMADAN, country_code: "BD".to_owned(), hijri_year: 1448, first_day: "2027-02-09".to_owned(), days: 30, status: SeasonStatus::Expected, source_id: Some(1), times_on: Some("2026-12-26".to_owned()) }],
        generics: vec![from_value::<medicine_generic::Model>(json!({ "id": 7, "slug": "insulin", "name": "Insulin", "group_name": text("Insulin"), "food_timing": "any", "how_to_take": text(""), "source_id": 1, "label_set_id": null, "label_synced": null, "label_text": null, "active": true, "media_id": null })).expect("generic")],
        tiers: vec![tier::Model { id: 1, slug: "free".to_owned(), name: text("Free"), summary: text(""), price_bdt: None, is_default: true, active: true, sort: 0 }],
        tier_features: vec![tier_feature::Model { tier_id: 1, feature: FeatureKey::DietModes, value: 0 }, tier_feature::Model { tier_id: 1, feature: FeatureKey::Conditions, value: 1 }],
        ..CatalogSnapshot::default()
    }
}

fn person(mode: &str, conditions: &[i32]) -> FullProfile {
    let profile: profile::Model = from_value(json!({
        "id": 1, "user_id": 1, "name": "Test", "relation": "me", "birth_year": null, "gender": Gender::Female, "country": "BD",
        "pregnancy": Pregnancy::None, "mode": mode, "allergies": [], "surgeries": [], "sort": 0, "height_cm": null, "waist_cm": null,
        "activity": null, "sleep_hours": null, "budget": null, "allergens": []
    }))
    .expect("profile");
    let conditions = conditions.iter().map(|id| from_value::<profile_condition::Model>(json!({ "profile_id": 1, "condition_id": id, "diagnosed_year": null })).expect("condition")).collect();
    FullProfile { profile, conditions, medicines: vec![], labs: vec![], fasts: vec![] }
}

fn insulin(stopped_on: Option<&str>) -> profile_medicine::Model {
    from_value(json!({ "id": 1, "profile_id": 1, "medicine_id": null, "generic_id": 7, "custom_name": "", "dose_text": "", "times": [], "food_timing": "any", "started_on": null, "stopped_on": stopped_on, "note": "" })).expect("medicine")
}

fn facts<'person>(condition_ids: &'person [i32], pregnancy: Pregnancy, generic_ids: &'person [i32]) -> Facts<'person> {
    Facts { condition_ids, pregnancy, age_group: None, generic_ids }
}

#[test]
fn a_free_account_keeps_ramadan_and_still_needs_a_plan_for_16_8() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let free = Entitlements::of(&index, None);
    let fasting = personal::plan(&data, Locale::En, &person("ramadan", &[]), &[], &free, None).expect("plan");
    assert_eq!(fasting.plan.mode.expect("mode").brief.slug, "ramadan");
    assert!(!fasting.limited.mode);
    let window = personal::plan(&data, Locale::En, &person("intermittent-16-8", &[]), &[], &free, None).expect("plan");
    assert_eq!(window.plan.mode.expect("mode").brief.slug, "everyday");
    assert!(window.limited.mode);
}

#[test]
fn safety_notes_are_not_cut_by_the_tier() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    // the free tier counts one condition; the fasting notes still speak of all three
    let plan = personal::plan(&data, Locale::En, &person("ramadan", &[MIGRAINE, GOUT, DIABETES]), &[], &Entitlements::of(&index, None), None).expect("plan");
    assert_eq!(plan.plan.profile.conditions.len(), 1);
    assert_eq!(plan.plan.mode.expect("mode").conditions.len(), 3);
}

#[test]
fn a_draft_is_never_shown_and_never_silent() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let found = fasting::notice(&index, "BD", &facts(&[GOUT], Pregnancy::Pregnant, &[]), vec![], TODAY).expect("notice");
    assert_eq!(found.reasons.len(), 2);
    assert_eq!(found.conditions, ["gout", "pregnant"]);
    assert!(found.reasons.iter().all(|reason| !reason.noted && reason.reason == "Ask your doctor" && reason.source.is_none()));
}

#[test]
fn the_notice_names_reviewed_reasons_and_skips_take_care() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let found = fasting::notice(&index, "BD", &facts(&[DIABETES, MIGRAINE], Pregnancy::None, &[7]), vec!["Insulin".to_owned()], TODAY).expect("notice");
    let titles: Vec<&str> = found.reasons.iter().map(|reason| reason.title.as_str()).collect();
    assert_eq!(titles, ["diabetes", "insulin"]);
    assert_eq!((found.days_left, found.confirmed), (45, false));
    // the list for the doctor holds every condition, also the "take care" ones
    assert_eq!(found.conditions, ["diabetes", "migraine"]);
    assert_eq!(found.medicines, ["Insulin"]);
}

#[test]
fn nobody_without_a_reason_is_alarmed() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    assert!(fasting::notice(&index, "BD", &facts(&[], Pregnancy::None, &[]), vec![], TODAY).is_none());
    assert!(fasting::notice(&index, "BD", &facts(&[MIGRAINE], Pregnancy::None, &[]), vec![], TODAY).is_none());
}

#[test]
fn the_notice_starts_sixty_days_before_and_ends_with_the_first_fast() {
    let mut data = snapshot();
    let at = |data: &CatalogSnapshot, country: &str, today: &str| fasting::notice(&CatalogIndex::new(data, Locale::En), country, &facts(&[DIABETES], Pregnancy::None, &[]), vec![], today).map(|found| found.days_left);
    assert_eq!(at(&data, "BD", "2026-12-10"), None);
    assert_eq!(at(&data, "BD", "2026-12-11"), Some(60));
    assert_eq!(at(&data, "BD", "2027-02-08"), Some(1));
    assert_eq!(at(&data, "BD", "2027-02-09"), None);
    assert_eq!(at(&data, "IN", TODAY), None);
    // admin switched the mode off
    data.modes[1].active = false;
    assert_eq!(at(&data, "BD", TODAY), None);
}

#[test]
fn a_stopped_medicine_raises_no_caution() {
    let data = snapshot();
    let index = CatalogIndex::new(&data, Locale::En);
    let rights = Entitlements::of(&index, None);
    let cautions = |stopped_on: Option<&str>| {
        let mut taking = person("ramadan", &[]);
        taking.medicines = vec![insulin(stopped_on)];
        personal::plan(&data, Locale::En, &taking, &[], &rights, None).expect("plan").plan.mode.expect("mode").cautions.len()
    };
    assert_eq!(cautions(None), 1);
    assert_eq!(cautions(Some("2026-11-01")), 0);
}

#[test]
fn the_reviewer_sees_drafts_first() {
    let data = snapshot();
    let notes = review::mode_notes(&CatalogIndex::new(&data, Locale::En));
    assert_eq!(notes.len(), 6);
    assert!(!notes[0].active && !notes[1].active && notes[2].active);
}
