//! The medicine library: a filtered, sorted, cursor-paged list of generics from the catalogue snapshot (so no query per page), and one
//! medicine's detail with its food notes and medicine conflicts. Pure over the snapshot except for the brands the caller passes in.
use crate::app::dtos::account::DrugConflictDto;
use crate::app::dtos::library::{BrandDto, MedicineCheckDto, LibraryQuery, MedicineCardDto, MedicineDetailDto, MedicineGroupDto, MedicinePageDto, MedicineWhenDto};
use crate::app::enums::{FoodTiming, Locale};
use crate::app::exceptions::AppError;
use crate::app::models::{medicine, medicine_generic};
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::catalog::media_url;
use crate::app::services::medication::{self, group_slug};
use crate::app::services::CatalogIndex;
use std::collections::{HashMap, HashSet};

const DEFAULT_LIMIT: usize = 24;
const MAX_LIMIT: usize = 60;

fn timing_of(text: &str) -> Option<FoodTiming> {
    match text {
        "empty_stomach" => Some(FoodTiming::EmptyStomach),
        "before_food" => Some(FoodTiming::BeforeFood),
        "with_food" => Some(FoodTiming::WithFood),
        "after_food" => Some(FoodTiming::AfterFood),
        "any" => Some(FoodTiming::Any),
        _ => None,
    }
}

fn card(index: &CatalogIndex<'_>, item: &medicine_generic::Model, food: &HashMap<i32, u32>, drug: &HashMap<i32, u32>) -> MedicineCardDto {
    let brief = medication::generic_brief(index, item);
    MedicineCardDto {
        slug: brief.slug,
        name: brief.name,
        group: brief.group,
        group_slug: group_slug(item),
        food_timing: item.food_timing,
        how_to_take: brief.how_to_take,
        food_notes: food.get(&item.id).copied().unwrap_or(0),
        drug_conflicts: drug.get(&item.id).copied().unwrap_or(0),
        image: media_url(item.media_id),
    }
}

fn counts(snapshot: &CatalogSnapshot) -> (HashMap<i32, u32>, HashMap<i32, u32>) {
    let mut food = HashMap::new();
    for row in &snapshot.medicine_foods {
        *food.entry(row.generic_id).or_insert(0) += 1;
    }
    let mut drug = HashMap::new();
    for row in &snapshot.medicine_interactions {
        *drug.entry(row.first_id).or_insert(0) += 1;
        *drug.entry(row.second_id).or_insert(0) += 1;
    }
    (food, drug)
}

pub fn page(snapshot: &CatalogSnapshot, query: &LibraryQuery, locale: Locale) -> MedicinePageDto {
    let index = CatalogIndex::new(snapshot, locale);
    let (food, drug) = counts(snapshot);
    let needle = query.q.as_deref().unwrap_or_default().trim().to_lowercase();
    let groups: HashSet<String> = query.group.as_deref().unwrap_or_default().split(',').filter(|part| !part.is_empty()).map(str::to_owned).collect();
    let timings: HashSet<FoodTiming> = query.timing.as_deref().unwrap_or_default().split(',').filter_map(timing_of).collect();
    let all: Vec<MedicineCardDto> = snapshot.generics.iter().filter(|item| item.active).map(|item| card(&index, item, &food, &drug)).collect();
    let by_text = |item: &MedicineCardDto| needle.is_empty() || item.name.to_lowercase().contains(&needle) || item.group.to_lowercase().contains(&needle);
    let by_timing = |item: &MedicineCardDto| timings.is_empty() || timings.contains(&item.food_timing);
    // a group's count is what choosing it would show, the words and the timing kept; a group with none stays listed at zero so the row
    // does not jump about as filters are chosen
    let mut facets: Vec<MedicineGroupDto> = Vec::new();
    for item in &all {
        let shown = u32::from(by_text(item) && by_timing(item));
        match facets.iter_mut().find(|group| group.slug == item.group_slug) {
            Some(group) => group.count += shown,
            None => facets.push(MedicineGroupDto { slug: item.group_slug.clone(), name: item.group.clone(), count: shown }),
        }
    }
    facets.sort_by(|first, second| first.name.cmp(&second.name));
    let by_group = |item: &MedicineCardDto| groups.is_empty() || groups.contains(&item.group_slug);
    let timings_facet: Vec<MedicineWhenDto> = [FoodTiming::EmptyStomach, FoodTiming::BeforeFood, FoodTiming::WithFood, FoodTiming::AfterFood, FoodTiming::Any]
        .into_iter()
        .map(|value| MedicineWhenDto { value, count: u32::try_from(all.iter().filter(|item| item.food_timing == value && by_text(item) && by_group(item)).count()).unwrap_or(u32::MAX) })
        .collect();
    let mut shown: Vec<MedicineCardDto> = all.into_iter().filter(|item| by_text(item) && by_timing(item) && by_group(item)).collect();
    let by_name = |first: &MedicineCardDto, second: &MedicineCardDto| first.name.to_lowercase().cmp(&second.name.to_lowercase());
    let timing_rank = |item: &MedicineCardDto| [FoodTiming::EmptyStomach, FoodTiming::BeforeFood, FoodTiming::WithFood, FoodTiming::AfterFood, FoodTiming::Any].iter().position(|value| *value == item.food_timing).unwrap_or(usize::MAX);
    match query.sort.as_deref() {
        Some("conflicts") => shown.sort_by(|first, second| (second.food_notes + second.drug_conflicts).cmp(&(first.food_notes + first.drug_conflicts)).then_with(|| by_name(first, second))),
        Some("food_notes") => shown.sort_by(|first, second| second.food_notes.cmp(&first.food_notes).then_with(|| by_name(first, second))),
        Some("drug_conflicts") => shown.sort_by(|first, second| second.drug_conflicts.cmp(&first.drug_conflicts).then_with(|| by_name(first, second))),
        Some("group") => shown.sort_by(|first, second| first.group.to_lowercase().cmp(&second.group.to_lowercase()).then_with(|| by_name(first, second))),
        Some("timing") => shown.sort_by(|first, second| timing_rank(first).cmp(&timing_rank(second)).then_with(|| by_name(first, second))),
        Some("za") => shown.sort_by(|first, second| by_name(second, first)),
        _ => shown.sort_by(by_name),
    }
    let total = shown.len();
    let start = query.cursor.as_deref().and_then(|cursor| cursor.parse::<usize>().ok()).unwrap_or(0).min(total);
    let limit = query.limit.unwrap_or(DEFAULT_LIMIT).clamp(1, MAX_LIMIT);
    let end = (start + limit).min(total);
    MedicinePageDto {
        items: shown.drain(start..end).collect(),
        next_cursor: (end < total).then(|| end.to_string()),
        total: u32::try_from(total).unwrap_or(u32::MAX),
        groups: facets,
        timings: timings_facet,
    }
}

/// How many medicines can be looked at together.
const MOST_TOGETHER: usize = 10;

/// What is recorded among some medicines, and between each and food.
pub fn check(snapshot: &CatalogSnapshot, with: &str, locale: Locale) -> Result<MedicineCheckDto, AppError> {
    let mut asked: Vec<&str> = Vec::new();
    for slug in with.split(',').map(str::trim).filter(|slug| !slug.is_empty()) {
        if !asked.contains(&slug) {
            asked.push(slug);
        }
    }
    if asked.len() > MOST_TOGETHER {
        return Err(AppError::field("with", &format!("at most {MOST_TOGETHER} medicines")));
    }
    let known = |slug: &str| snapshot.generics.iter().find(|item| item.active && item.slug == slug);
    let index = CatalogIndex::new(snapshot, locale);
    let (food, drug) = counts(snapshot);
    let found: Vec<&medicine_generic::Model> = asked.iter().filter_map(|slug| known(slug)).collect();
    Ok(MedicineCheckDto {
        medicines: found.iter().map(|item| card(&index, item, &food, &drug)).collect(),
        unknown: asked.iter().filter(|slug| known(slug).is_none()).map(|slug| (*slug).to_owned()).collect(),
        report: medication::report(&index, &found.iter().map(|item| item.id).collect::<Vec<_>>(), &HashSet::new()),
    })
}

pub fn detail(snapshot: &CatalogSnapshot, slug: &str, locale: Locale, brands: Vec<medicine::Model>) -> Result<MedicineDetailDto, AppError> {
    let item = snapshot.generics.iter().find(|item| item.active && item.slug == slug).ok_or(AppError::NotFound("medicine"))?;
    let index = CatalogIndex::new(snapshot, locale);
    let (food, drug) = counts(snapshot);
    let named = |id: i32| snapshot.generics.iter().find(|other| other.id == id);
    let drugs = snapshot
        .medicine_interactions
        .iter()
        .filter(|row| row.first_id == item.id || row.second_id == item.id)
        .filter_map(|row| {
            let (first, second) = (named(row.first_id)?, named(row.second_id)?);
            Some(DrugConflictDto {
                first: first.name.clone(),
                second: second.name.clone(),
                first_slug: first.slug.clone(),
                second_slug: second.slug.clone(),
                severity: row.severity,
                reason: index.text(&row.reason),
                source: index.source(row.source_id),
            })
        })
        .collect();
    let group = group_slug(item);
    let related = snapshot
        .generics
        .iter()
        .filter(|other| other.active && other.id != item.id && group_slug(other) == group)
        .take(6)
        .map(|other| card(&index, other, &food, &drug))
        .collect();
    Ok(MedicineDetailDto {
        generic: medication::generic_brief(&index, item),
        image: media_url(item.media_id),
        group_slug: group,
        foods: medication::report(&index, &[item.id], &HashSet::new()).foods,
        drugs,
        brands: brands.into_iter().map(|row| BrandDto { id: row.id, brand: row.brand, company: row.company, strength: row.strength, form: row.form }).collect(),
        related,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn data() -> CatalogSnapshot {
        let generic = |id: i32, slug: &str, active: bool| json!({ "id": id, "slug": slug, "name": slug, "group_name": { "en": "Group" }, "food_timing": "any", "how_to_take": {}, "source_id": null, "label_set_id": null, "label_synced": null, "label_text": null, "active": active });
        serde_json::from_value(json!({
            "countries": [], "timing": [], "habits": [], "meal_slots": [], "notes": [], "conditions": [], "categories": [], "foods": [], "rules": [],
            "generics": [generic(1, "one", true), generic(2, "two", true), generic(3, "three", true), generic(4, "hidden", false)],
            "medicine_interactions": [{ "id": 1, "first_id": 1, "second_id": 2, "severity": "serious", "reason": { "en": "Together they" }, "source_id": null }],
            "medicine_foods": [{ "id": 1, "generic_id": 1, "item": { "en": "Alcohol" }, "foods": [], "severity": "caution", "advice": { "en": "Little" }, "source_id": null, "sort": 1 }]
        }))
        .expect("snapshot")
    }

    #[test]
    fn a_conflict_shows_only_when_both_are_there() {
        let data = data();
        let both = check(&data, "one, two,one", Locale::En).expect("a check");
        assert_eq!(both.medicines.len(), 2, "named twice, taken once");
        assert_eq!((both.report.drugs.len(), both.report.foods.len()), (1, 1));
        let other = check(&data, "one,three", Locale::En).expect("a check");
        assert_eq!((other.report.drugs.len(), other.report.foods.len()), (0, 1));
    }

    #[test]
    fn what_the_library_does_not_have_is_named() {
        let found = check(&data(), "one,hidden,nope", Locale::En).expect("a check");
        assert_eq!(found.unknown, ["hidden", "nope"]);
        assert!(check(&data(), "", Locale::En).expect("a check").medicines.is_empty());
        assert!(check(&data(), "a,b,c,d,e,f,g,h,i,j,k", Locale::En).is_err());
    }
}
