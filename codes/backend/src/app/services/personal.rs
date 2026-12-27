//! A signed-in person's side: their profiles as DTOs, and their plan — the shared plan engine run for one profile, then
//! shaped by the tier (conditions counted, suggestions cut from the "eat more" list only, never from avoid / go easy),
//! with meal alternatives and medicine checks when the tier has them.
use crate::app::dtos::account::{LabDto, LimitedDto, MealOptionsDto, MedicineDayPartDto, MyMedicinesDto, PersonalPlanDto, ProfileConditionDto, PersonDto, ProfileMedicineDto};
use crate::app::dtos::mode::FastingReasonDto;
use crate::app::dtos::plan::{CriteriaDto, LabReadingDto, MealItemDto, PlanRequest};
use crate::app::dtos::treat_day::{TreatDayInputDto, TreatNextDto};
use crate::app::enums::{AgeGroup, Allergen, DayPart, FeatureKey, FoodTiming, Locale, Verdict};
use crate::app::exceptions::AppError;
use crate::app::models::{medicine, medicine_generic, place, profile_medicine};
use crate::app::repositories::{CatalogSnapshot, FullProfile};
use crate::app::services::entitlements::Entitlements;
use crate::app::services::fast_place::{FastPlace, Wish};
use crate::app::services::fast_times::{self, Now, Season};
use crate::app::services::{diet_mode, fast_menu, fasting, medication, treat_day, CatalogIndex, PlanService};
use crate::app::support::clock::{current_year, today};
use serde_json::Value;
use std::collections::{BTreeMap, HashSet};

const EVERYDAY: &str = "everyday";
/// "unlimited" alternatives still means a readable number of plates
const MAX_ALTERNATIVES: usize = 5;

fn strings(value: &Value) -> Vec<String> {
    value.as_array().map(|items| items.iter().filter_map(Value::as_str).map(str::to_owned).collect()).unwrap_or_default()
}

pub fn age_of(birth_year: Option<i16>) -> Option<u8> {
    birth_year.and_then(|year| u8::try_from(current_year() - i32::from(year)).ok())
}

/// The generic each current (not stopped) medicine belongs to: the brand's, else the one picked directly.
pub fn current_generics(person: &FullProfile, brands: &[medicine::Model]) -> Vec<i32> {
    person
        .medicines
        .iter()
        .filter(|row| row.stopped_on.is_none())
        .filter_map(|row| row.medicine_id.and_then(|id| brands.iter().find(|brand| brand.id == id).map(|brand| brand.generic_id)).or(row.generic_id))
        .collect()
}

/// The closed-list allergens saved on a profile (anything else in the column is ignored).
pub fn allergens_of(value: &serde_json::Value) -> Vec<Allergen> {
    value.as_array().map(|items| items.iter().filter_map(|item| serde_json::from_value::<Allergen>(item.clone()).ok()).collect()).unwrap_or_default()
}

/// What the engine can weigh about this person: body measures, habits, allergens, budget and every lab value (oldest first).
pub fn criteria_of(person: &FullProfile) -> CriteriaDto {
    let item = &person.profile;
    CriteriaDto {
        height_cm: item.height_cm.and_then(|value| u16::try_from(value).ok()),
        weight_kg: None,
        waist_cm: item.waist_cm.and_then(|value| u16::try_from(value).ok()),
        activity: item.activity,
        sleep_hours: item.sleep_hours,
        allergens: allergens_of(&item.allergens),
        budget: item.budget,
        labs: person.labs.iter().map(|row| LabReadingDto { kind: row.kind, value: row.value }).collect(),
        pregnancy: Some(item.pregnancy),
    }
}

type Known<'data> = (Option<&'data medicine::Model>, Option<&'data medicine_generic::Model>);

/// The brand and the generic behind a saved medicine, when the catalogue knows them.
fn known_as<'data>(index: &CatalogIndex<'data>, row: &profile_medicine::Model, brands: &'data [medicine::Model]) -> Known<'data> {
    let brand = row.medicine_id.and_then(|id| brands.iter().find(|found| found.id == id));
    let generic_id = brand.map(|found| found.generic_id).or(row.generic_id);
    (brand, generic_id.and_then(|id| index.snapshot.generics.iter().find(|found| found.id == id)))
}

/// What the person calls it: the brand, else the name they typed, else the generic.
fn medicine_name(row: &profile_medicine::Model, brand: Option<&medicine::Model>, generic: Option<&medicine_generic::Model>) -> String {
    let own = |text: &String| !text.is_empty();
    brand.map(|found| found.brand.clone()).filter(own).or_else(|| Some(row.custom_name.clone()).filter(own)).or_else(|| generic.map(|found| found.name.clone())).unwrap_or_default()
}

fn condition_ids(person: &FullProfile) -> Vec<i32> {
    person.conditions.iter().map(|row| row.condition_id).collect()
}

fn facts_of<'person>(person: &FullProfile, condition_ids: &'person [i32], generic_ids: &'person [i32]) -> diet_mode::Facts<'person> {
    diet_mode::Facts { condition_ids, pregnancy: person.profile.pregnancy, age_group: age_of(person.profile.birth_year).map(AgeGroup::from_age), generic_ids }
}

/// Why this person should see a doctor before a voluntary fast (empty = no reason known).
pub fn doctor_first(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model]) -> Vec<FastingReasonDto> {
    fasting::doctor_first(index, &facts_of(person, &condition_ids(person), &current_generics(person, brands)))
}

/// The names of the medicines a person takes now (stopped ones left out).
fn taking_names(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model]) -> Vec<String> {
    person
        .medicines
        .iter()
        .filter(|row| row.stopped_on.is_none())
        .map(|row| {
            let (brand, generic) = known_as(index, row, brands);
            medicine_name(row, brand, generic)
        })
        .filter(|name| !name.is_empty())
        .collect()
}

fn medicines_of(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model]) -> Vec<ProfileMedicineDto> {
    person
        .medicines
        .iter()
        .map(|row| {
            let (brand, generic) = known_as(index, row, brands);
            let name = medicine_name(row, brand, generic);
            ProfileMedicineDto {
                id: row.id,
                name,
                generic: generic.map(|found| medication::generic_brief(index, found)),
                company: brand.map(|found| found.company.clone()),
                strength: brand.map(|found| found.strength.clone()),
                form: brand.map(|found| found.form),
                dose_text: row.dose_text.clone(),
                times: day_parts(&row.times),
                food_timing: row.food_timing,
                started_on: row.started_on.clone(),
                stopped_on: row.stopped_on.clone(),
                note: row.note.clone(),
            }
        })
        .collect()
}

/// The times of day saved with a medicine, in the order of the day (anything else in the column is ignored).
fn day_parts(value: &Value) -> Vec<DayPart> {
    let saved: Vec<DayPart> = value.as_array().into_iter().flatten().filter_map(|item| serde_json::from_value(item.clone()).ok()).collect();
    DayPart::ALL.into_iter().filter(|part| saved.contains(part)).collect()
}

/// What comes before the plate stands before what comes after it.
fn plate_order(timing: FoodTiming) -> u8 {
    match timing {
        FoodTiming::EmptyStomach => 0,
        FoodTiming::BeforeFood => 1,
        FoodTiming::WithFood => 2,
        FoodTiming::AfterFood => 3,
        FoodTiming::Any => 4,
    }
}

/// A person's medicines laid out over their day, and what is recorded among them.
pub fn my_medicines(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model]) -> MyMedicinesDto {
    let (stopped, mut taking): (Vec<_>, Vec<_>) = medicines_of(index, person, brands).into_iter().partition(|item| item.stopped_on.is_some());
    taking.sort_by_key(|item| plate_order(item.food_timing));
    let at = |part: DayPart| taking.iter().filter(|item| item.times.contains(&part)).cloned().collect();
    MyMedicinesDto {
        profile_id: person.profile.id,
        taking: u32::try_from(taking.len()).unwrap_or(u32::MAX),
        day: DayPart::ALL.into_iter().map(|part| MedicineDayPartDto { part, medicines: at(part) }).collect(),
        no_time: taking.iter().filter(|item| item.times.is_empty()).cloned().collect(),
        checks: medication::report(index, &current_generics(person, brands), &HashSet::new()),
        stopped,
    }
}

pub fn profile_dto(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model], history: bool) -> PersonDto {
    let item = &person.profile;
    PersonDto {
        id: item.id,
        name: item.name.clone(),
        relation: item.relation,
        birth_year: item.birth_year,
        age: age_of(item.birth_year),
        gender: item.gender,
        country: item.country.clone(),
        pregnancy: item.pregnancy,
        mode: item.mode.clone(),
        allergies: strings(&item.allergies),
        surgeries: strings(&item.surgeries),
        height_cm: item.height_cm,
        waist_cm: item.waist_cm,
        activity: item.activity,
        sleep_hours: item.sleep_hours,
        budget: item.budget,
        allergens: allergens_of(&item.allergens),
        place: item.place.clone(),
        time_method: item.time_method.clone(),
        night: item.night_rule,
        madhab: item.madhab,
        fasts: person.fasts.clone(),
        conditions: person
            .conditions
            .iter()
            .filter_map(|row| index.condition(row.condition_id).map(|condition| ProfileConditionDto { condition: index.tag(condition), diagnosed_year: row.diagnosed_year }))
            .collect(),
        medicines: medicines_of(index, person, brands),
        labs: if history {
            person.labs.iter().map(|row| LabDto { id: row.id, kind: row.kind, value: row.value, unit: row.kind.unit().to_owned(), taken_on: row.taken_on.clone(), note: row.note.clone() }).collect()
        } else {
            Vec::new()
        },
    }
}

/// Interchangeable plates for a meal: group the slot's foods by food group (skipping anything marked avoid), then the
/// n-th plate takes the n-th food of every group (wrapping), so each plate is balanced and plates differ.
pub fn alternatives(index: &CatalogIndex<'_>, items: &[MealItemDto], wanted: usize) -> Vec<Vec<MealItemDto>> {
    let mut groups: BTreeMap<String, Vec<&MealItemDto>> = BTreeMap::new();
    for item in items.iter().filter(|item| item.verdict != Verdict::Avoid) {
        let group = index.food_by_slug(&item.slug).map(|food| index.category_slug(food.category_id)).unwrap_or_default();
        groups.entry(group).or_default().push(item);
    }
    let widest = groups.values().map(Vec::len).max().unwrap_or(0);
    let mut plates: Vec<Vec<MealItemDto>> = Vec::new();
    for round in 0..widest.min(wanted) {
        let plate: Vec<MealItemDto> = groups.values().map(|foods| foods[round % foods.len()].clone()).collect();
        let key: Vec<&str> = plate.iter().map(|item| item.slug.as_str()).collect();
        if !plates.iter().any(|seen| seen.iter().map(|item| item.slug.as_str()).collect::<Vec<_>>() == key) {
            plates.push(plate);
        }
    }
    plates
}

/// How the person wants their fasting times worked out.
pub fn wish(person: &FullProfile) -> Wish {
    Wish { method: person.profile.time_method.clone(), night: person.profile.night_rule }
}

/// Today where the person is, and the fast that is on or comes next there.
fn calendar<'snapshot>(index: &CatalogIndex<'snapshot>, person: &FullProfile, place: Option<&'snapshot place::Model>) -> (String, Option<Season<'snapshot>>) {
    let today = Now::of(place.and_then(|row| FastPlace::new(index, row, &wish(person))).as_ref()).today;
    let country = place.map_or(person.profile.country.as_str(), |item| item.country_code.as_str());
    let season = fast_times::current(index, country, &today);
    (today, season)
}

pub fn next_treat_day(index: &CatalogIndex<'_>, person: &FullProfile, place: Option<&place::Model>) -> Option<TreatNextDto> {
    let (today, season) = calendar(index, person, place);
    treat_day::next_of(&person.profile, season.as_ref(), &today)
}

/// May this person turn the treat day on like this, and was there something to ask a doctor?
pub fn check_treat_day(index: &CatalogIndex<'_>, person: &FullProfile, brands: &[medicine::Model], input: &TreatDayInputDto) -> Result<bool, AppError> {
    treat_day::check(index, person.profile.birth_year, &facts_of(person, &condition_ids(person), &current_generics(person, brands)), input)
}

pub fn plan(snapshot: &CatalogSnapshot, locale: Locale, person: &FullProfile, brands: &[medicine::Model], rights: &Entitlements<'_>, place: Option<&place::Model>) -> Result<PersonalPlanDto, AppError> {
    let index = CatalogIndex::new(snapshot, locale);
    let mut limited = LimitedDto::default();
    let mut slugs: Vec<String> = person.conditions.iter().filter_map(|row| index.condition(row.condition_id)).map(|condition| condition.slug.clone()).collect();
    if let Some(cap) = rights.count(FeatureKey::Conditions) {
        if slugs.len() > cap {
            limited.conditions = slugs.split_off(cap).iter().filter_map(|slug| index.condition_by_slug(slug)).map(|condition| index.text(&condition.name)).collect();
        }
    }
    let mut mode = person.profile.mode.clone();
    let needs_tier = diet_mode::find(&index, &mode).is_some_and(|found| found.kind.needs_tier());
    if needs_tier && !rights.allows(FeatureKey::DietModes) {
        mode = EVERYDAY.to_owned();
        limited.mode = true;
    }
    let request = PlanRequest {
        country: person.profile.country.clone(),
        age: age_of(person.profile.birth_year).unwrap_or(35),
        gender: person.profile.gender,
        conditions: slugs,
        mode: Some(mode),
        place: person.profile.place.clone(),
        time_method: person.profile.time_method.clone(),
        night: person.profile.night_rule,
        criteria: Some(criteria_of(person)),
    };
    let mut plan = PlanService::build(snapshot, &request, locale)?;
    if let Some(cap) = rights.count(FeatureKey::Suggestions) {
        if plan.foods.recommended.len() > cap {
            limited.suggestions = plan.foods.recommended.len() - cap;
            plan.foods.recommended.truncate(cap);
        }
    }
    let wanted = rights.count(FeatureKey::MealAlternatives).unwrap_or(MAX_ALTERNATIVES).min(MAX_ALTERNATIVES);
    let alternatives = plan.meals.iter().map(|meal| MealOptionsDto { slot: meal.slug.clone(), options: alternatives(&index, &meal.items, wanted) }).collect();
    let taking = current_generics(person, brands);
    // safety is never cut by the tier: every condition and medicine counts here, also those the plan itself leaves out
    let every_condition = condition_ids(person);
    let facts = facts_of(person, &every_condition, &taking);
    let chosen = plan.mode.as_ref().and_then(|mode| diet_mode::find(&index, &mode.brief.slug));
    plan.mode = chosen.map(|mode| diet_mode::detail(&index, mode, Some(&facts)));
    plan.menu = chosen.and_then(|mode| fast_menu::build(&index, mode, &every_condition, &allergens_of(&person.profile.allergens)));
    let (day, season) = calendar(&index, person, place);
    let treat = Some(FeatureKey::TreatDay).filter(|key| rights.allows(*key)).and_then(|_| treat_day::view(&index, &person.profile, &facts, season.as_ref(), &day));
    limited.treat_day = person.profile.treat_weekday.is_some() && !rights.allows(FeatureKey::TreatDay);
    let medication = if rights.allows(FeatureKey::Medicines) {
        let mut plan_foods: HashSet<String> = plan.meals.iter().flat_map(|meal| meal.items.iter().map(|item| item.slug.clone())).collect();
        plan_foods.extend([&plan.foods.avoid, &plan.foods.limit, &plan.foods.recommended].into_iter().flatten().map(|food| food.slug.clone()));
        plan_foods.extend(plan.menu.iter().flat_map(|menu| fast_menu::food_slugs(&index, menu)));
        plan_foods.extend(treat.iter().flat_map(|treat| treat_day::food_slugs(&index, treat)));
        Some(medication::report(&index, &taking, &plan_foods))
    } else {
        limited.medicines = !person.medicines.is_empty();
        None
    };
    let country = place.map_or(person.profile.country.as_str(), |item| item.country_code.as_str());
    let fasting = fasting::notice(&index, country, &facts, taking_names(&index, person, brands), &today());
    Ok(PersonalPlanDto {
        profile_id: person.profile.id,
        plan,
        alternatives,
        medication,
        limited,
        fasting,
        treat,
        place: person.profile.place.clone(),
        time_method: person.profile.time_method.clone(),
        night: person.profile.night_rule,
    })
}
