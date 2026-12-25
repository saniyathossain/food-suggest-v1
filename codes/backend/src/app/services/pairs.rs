//! Food combinations (GET /api/v1/pairs, a food's `pairs`, a planned meal's `pair_notes`) over the catalogue snapshot: both ends are
//! resolved from the in-memory food map, so no row costs a query. A pair whose either food is switched off is left out.
use crate::app::dtos::catalog::SourceDto;
use crate::app::dtos::pairs::{FoodPairDto, MealPairDto, PairCountDto, PairFoodDto, PairRowDto, PairsPageDto, PairsQuery};
use crate::app::enums::{Locale, PairKind};
use crate::app::exceptions::AppError;
use crate::app::models::food_pair;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::links::cursor_at;
use crate::app::services::CatalogIndex;
use crate::app::support::i18n::{matches, pick};
use std::cmp::Reverse;

const DEFAULT_LIMIT: usize = 24;
const MAX_LIMIT: usize = 60;

/// How a list is ordered: helpful kinds first then cautions (default), or by the first food's name.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Order {
    Kind,
    Name,
}

impl Order {
    fn parse(word: Option<&str>) -> Result<Self, AppError> {
        match word.map(str::trim).filter(|text| !text.is_empty()) {
            None | Some("kind") => Ok(Self::Kind),
            Some("az") => Ok(Self::Name),
            Some(_) => Err(AppError::field("sort", "kind or az")),
        }
    }
}

fn pair_food(index: &CatalogIndex<'_>, id: i32) -> Option<PairFoodDto> {
    let food = index.food(id)?;
    Some(PairFoodDto {
        slug: food.slug.clone(),
        name: index.text(&food.name),
        image: index.food_image(food),
        cutout: index.food_cutout(food),
        category: index.category_slug(food.category_id),
    })
}

fn source_of(snapshot: &CatalogSnapshot, id: Option<i32>, locale: Locale) -> Option<SourceDto> {
    let item = snapshot.sources.iter().find(|source| Some(source.id) == id)?;
    Some(SourceDto { title: pick(&item.title, locale), publisher: item.publisher.clone(), url: item.url.clone(), year: item.year })
}

fn live<'snapshot>(snapshot: &'snapshot CatalogSnapshot) -> impl Iterator<Item = &'snapshot food_pair::Model> {
    snapshot.food_pairs.iter().filter(|row| row.active)
}

/// The pairs of one food, helpful kinds first, then by the other food's name.
pub fn for_food(index: &CatalogIndex<'_>, food_id: i32) -> Vec<FoodPairDto> {
    let mut items: Vec<FoodPairDto> = live(index.snapshot)
        .filter(|row| row.first_food_id == food_id || row.second_food_id == food_id)
        .filter_map(|row| {
            let other = if row.first_food_id == food_id { row.second_food_id } else { row.first_food_id };
            Some(FoodPairDto {
                id: row.id,
                relation: row.relation,
                with: pair_food(index, other)?,
                reason: index.text(&row.reason),
                source: source_of(index.snapshot, row.source_id, index.locale),
            })
        })
        .collect();
    items.sort_by_cached_key(|item| (item.relation.rank(), item.with.name.to_lowercase(), item.id));
    items
}

/// Pairs among the foods of one meal, cautions first. Both foods must be in the meal.
pub fn for_meal(index: &CatalogIndex<'_>, food_ids: &[i32]) -> Vec<MealPairDto> {
    let mut found: Vec<(PairKind, MealPairDto)> = live(index.snapshot)
        .filter(|row| food_ids.contains(&row.first_food_id) && food_ids.contains(&row.second_food_id))
        .filter_map(|row| {
            let first = index.food(row.first_food_id)?;
            let second = index.food(row.second_food_id)?;
            Some((row.relation, MealPairDto { relation: row.relation, first: index.text(&first.name), second: index.text(&second.name), reason: index.text(&row.reason) }))
        })
        .collect();
    found.sort_by_key(|(kind, _)| Reverse(kind.rank()));
    found.into_iter().map(|(_, note)| note).collect()
}

fn kinds_of(word: Option<&str>) -> Result<Vec<PairKind>, AppError> {
    let Some(text) = word.map(str::trim).filter(|text| !text.is_empty()) else { return Ok(Vec::new()) };
    text.split(['|', ',']).map(|part| PairKind::parse(part).ok_or_else(|| AppError::field("kind", "pairs_well, boosts_absorption, avoid_together or keep_apart"))).collect()
}

/// The public list, a page at a time: one food's pairs (`food`) or every pair, filtered, counted per kind, ordered.
pub fn page(snapshot: &CatalogSnapshot, query: &PairsQuery, locale: Locale) -> Result<PairsPageDto, AppError> {
    let index = CatalogIndex::new(snapshot, locale);
    let kinds = kinds_of(query.kind.as_deref())?;
    let order = Order::parse(query.sort.as_deref())?;
    let subject = match query.food.as_deref().map(str::trim).filter(|slug| !slug.is_empty()) {
        Some(slug) => Some(index.food_by_slug(slug).ok_or(AppError::NotFound("food"))?.id),
        None => None,
    };
    let needle = query.q.as_deref().map(|text| text.trim().to_lowercase()).filter(|text| !text.is_empty());
    let mut rows: Vec<PairRowDto> = live(snapshot)
        .filter(|row| subject.is_none_or(|id| row.first_food_id == id || row.second_food_id == id))
        .filter(|row| needle.as_deref().is_none_or(|text| [row.first_food_id, row.second_food_id].iter().any(|id| named(&index, *id, text))))
        .filter_map(|row| {
            let (first, second) = (pair_food(&index, row.first_food_id)?, pair_food(&index, row.second_food_id)?);
            Some(PairRowDto { id: row.id, relation: row.relation, first, second, reason: index.text(&row.reason), source: source_of(snapshot, row.source_id, locale) })
        })
        .collect();
    let counts = PairKind::ALL
        .iter()
        .map(|kind| PairCountDto { kind: *kind, count: u32::try_from(rows.iter().filter(|row| row.relation == *kind).count()).unwrap_or(u32::MAX) })
        .collect();
    rows.retain(|row| kinds.is_empty() || kinds.contains(&row.relation));
    match order {
        Order::Kind => rows.sort_by_cached_key(|row| (row.relation.rank(), row.first.name.to_lowercase(), row.second.name.to_lowercase(), row.id)),
        Order::Name => rows.sort_by_cached_key(|row| (row.first.name.to_lowercase(), row.second.name.to_lowercase(), row.relation.rank(), row.id)),
    }
    let total = rows.len();
    let start = cursor_at(query.cursor.as_deref(), total)?;
    let stop = (start + query.limit.unwrap_or(DEFAULT_LIMIT).clamp(1, MAX_LIMIT)).min(total);
    let items = rows.drain(start..stop).collect();
    Ok(PairsPageDto { items, next_cursor: (stop < total).then(|| stop.to_string()), total: u32::try_from(total).unwrap_or(u32::MAX), counts })
}

/// A search word matches a food's slug or its name in either language.
fn named(index: &CatalogIndex<'_>, food_id: i32, text: &str) -> bool {
    index.food(food_id).is_some_and(|food| food.slug.contains(text) || matches(&food.name, text))
}
