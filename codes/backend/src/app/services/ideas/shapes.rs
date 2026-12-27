//! The JSON of a pattern (dish_patterns), read strictly: a pattern that does not read is left out, never half cooked.
use crate::app::models::dish_pattern;
use serde::Deserialize;
use serde_json::Value;
use std::collections::HashMap;

/// `pantry` is written for so many.
pub const PEOPLE: i16 = 2;

fn whole() -> f32 {
    1.0
}

/// A place in the dish and the foods that may stand there.
#[derive(Debug, Clone, Deserialize)]
pub struct Slot {
    pub key: String,
    pub foods: Vec<String>,
    /// of the food's usual amount for one person
    #[serde(default = "whole")]
    pub share: f32,
}

/// What goes in whatever the foods are: oil, onion, spices, water.
#[derive(Debug, Clone, Deserialize)]
pub struct Staple {
    pub food: Option<String>,
    pub form: Option<String>,
    pub item: Value,
    pub amount: Value,
    pub grams: Option<i16>,
    /// the dish works without it
    #[serde(default)]
    pub can_leave: bool,
}

pub struct Pattern<'a> {
    pub model: &'a dish_pattern::Model,
    pub moods: HashMap<String, i32>,
    pub slots: Vec<Slot>,
    pub pantry: Vec<Staple>,
}

impl<'a> Pattern<'a> {
    pub fn read(model: &'a dish_pattern::Model) -> Option<Self> {
        let read = || -> Result<Self, serde_json::Error> {
            Ok(Self {
                model,
                moods: serde_json::from_value(model.moods.clone())?,
                slots: serde_json::from_value(model.slots.clone())?,
                pantry: serde_json::from_value(model.pantry.clone())?,
            })
        };
        read().inspect_err(|error| tracing::warn!(what = "ideas.pattern", pattern = %model.slug, why = %error)).ok()
    }

    pub fn minutes(&self) -> i16 {
        self.model.prep_minutes + self.model.cook_minutes
    }
}
