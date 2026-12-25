//! Food combinations: which foods go well together and which are better not eaten together. One language per public response.
use crate::app::dtos::catalog::SourceDto;
use crate::app::enums::PairKind;
use serde::{Deserialize, Serialize};
use ts_rs::TS;

/// `?food=` slug (pairs of one food; omit for every pair) · `?kind=pairs_well|avoid_together` (kinds, `|` or `,`) · `?q=` words in
/// either food's name · `?sort=kind|az` (kind: helpful first, then cautions; az: by food name) · `?cursor=` from the last page's
/// next_cursor · `?limit=` 1 to 60 (24 by default) · `?lang=en|bn`.
#[derive(Debug, Default, Deserialize)]
pub struct PairsQuery {
    pub food: Option<String>,
    pub kind: Option<String>,
    pub q: Option<String>,
    pub sort: Option<String>,
    pub cursor: Option<String>,
    pub limit: Option<usize>,
    pub lang: Option<String>,
}

/// A food at one end of a pair: enough to draw a tile and link to its page.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct PairFoodDto {
    pub slug: String,
    pub name: String,
    pub image: Option<String>,
    /// the same food as a transparent image (no background), when one exists
    pub cutout: Option<String>,
    pub category: String,
}

/// A pair seen from one food: the other food, how they relate and why.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct FoodPairDto {
    pub id: i32,
    pub relation: PairKind,
    pub with: PairFoodDto,
    pub reason: String,
    pub source: Option<SourceDto>,
}

/// A pair as a list row (both foods named).
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PairRowDto {
    pub id: i32,
    pub relation: PairKind,
    pub first: PairFoodDto,
    pub second: PairFoodDto,
    pub reason: String,
    pub source: Option<SourceDto>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PairCountDto {
    pub kind: PairKind,
    pub count: u32,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PairsPageDto {
    pub items: Vec<PairRowDto>,
    /// pass back as ?cursor= for the next page; None on the last page
    pub next_cursor: Option<String>,
    /// rows that match the filters (all pages)
    pub total: u32,
    /// pairs per kind before the `kind` filter, so the chips can show live counts
    pub counts: Vec<PairCountDto>,
}

/// A pair of foods inside one planned meal, worded for the meal card.
#[derive(Debug, Clone, Serialize, TS)]
#[ts(export)]
pub struct MealPairDto {
    pub relation: PairKind,
    pub first: String,
    pub second: String,
    pub reason: String,
}
