//! The whole catalogue as one value: read once, cached, and shared by every service.
use crate::app::models::{audience_note, condition, condition_detail, country, criteria_note, diet_mode, diet_mode_caution, diet_mode_condition, diet_mode_dish, diet_mode_slot, diet_mode_tip, diet_mode_treat, dish_food, dish_pattern, district, fast_day, fast_day_note, fast_season, food, food_allergen, food_category, food_measure, food_media, food_pair, food_rule, food_subcategory, food_variant, food_variant_rule, habit, hijri_month, link, meal_slot, mood, medicine_food_interaction, medicine_generic, medicine_interaction, post, post_source, recipe, recipe_food, source, source_link, tier, tier_feature, time_method, timing_rule, treat_ask_first, treat_dish};
use serde::{Deserialize, Serialize};

/// The whole (small) catalog in one value, held in memory and shared. Services compute every response from it,
/// so a page view costs zero queries.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct CatalogSnapshot {
    pub countries: Vec<country::Model>,
    pub conditions: Vec<condition::Model>,
    pub categories: Vec<food_category::Model>,
    pub foods: Vec<food::Model>,
    pub rules: Vec<food_rule::Model>,
    pub timing: Vec<timing_rule::Model>,
    pub habits: Vec<habit::Model>,
    pub meal_slots: Vec<meal_slot::Model>,
    pub notes: Vec<audience_note::Model>,
    #[serde(default)]
    pub sources: Vec<source::Model>,
    #[serde(default)]
    pub source_links: Vec<source_link::Model>,
    #[serde(default)]
    pub variants: Vec<food_variant::Model>,
    #[serde(default)]
    pub variant_rules: Vec<food_variant_rule::Model>,
    #[serde(default)]
    pub food_media: Vec<food_media::Model>,
    #[serde(default)]
    pub modes: Vec<diet_mode::Model>,
    #[serde(default)]
    pub mode_slots: Vec<diet_mode_slot::Model>,
    #[serde(default)]
    pub mode_tips: Vec<diet_mode_tip::Model>,
    #[serde(default)]
    pub mode_conditions: Vec<diet_mode_condition::Model>,
    #[serde(default)]
    pub mode_cautions: Vec<diet_mode_caution::Model>,
    /// the menus of a mode's meals, and what to have only now and then
    #[serde(default)]
    pub mode_dishes: Vec<diet_mode_dish::Model>,
    #[serde(default)]
    pub mode_treats: Vec<diet_mode_treat::Model>,
    /// the favourites of the treat day, and who is asked to see a doctor before it
    #[serde(default)]
    pub treat_dishes: Vec<treat_dish::Model>,
    #[serde(default)]
    pub treat_ask_first: Vec<treat_ask_first::Model>,
    /// what a dish is put together from (services/ideas)
    #[serde(default)]
    pub moods: Vec<mood::Model>,
    #[serde(default)]
    pub dish_foods: Vec<dish_food::Model>,
    #[serde(default)]
    pub dish_patterns: Vec<dish_pattern::Model>,
    #[serde(default)]
    pub food_measures: Vec<food_measure::Model>,
    #[serde(default)]
    pub fast_seasons: Vec<fast_season::Model>,
    #[serde(default)]
    pub districts: Vec<district::Model>,
    /// lunar months in order, the days people fast on, and how times are worked out
    #[serde(default)]
    pub hijri_months: Vec<hijri_month::Model>,
    #[serde(default)]
    pub fast_days: Vec<fast_day::Model>,
    #[serde(default)]
    pub fast_day_notes: Vec<fast_day_note::Model>,
    #[serde(default)]
    pub time_methods: Vec<time_method::Model>,
    #[serde(default)]
    pub subcategories: Vec<food_subcategory::Model>,
    #[serde(default)]
    pub recipes: Vec<recipe::Model>,
    #[serde(default)]
    pub recipe_foods: Vec<recipe_food::Model>,
    #[serde(default)]
    pub posts: Vec<post::Model>,
    #[serde(default)]
    pub post_sources: Vec<post_source::Model>,
    #[serde(default)]
    pub tiers: Vec<tier::Model>,
    #[serde(default)]
    pub tier_features: Vec<tier_feature::Model>,
    #[serde(default)]
    pub generics: Vec<medicine_generic::Model>,
    #[serde(default)]
    pub medicine_interactions: Vec<medicine_interaction::Model>,
    #[serde(default)]
    pub medicine_foods: Vec<medicine_food_interaction::Model>,
    #[serde(default)]
    pub food_allergens: Vec<food_allergen::Model>,
    #[serde(default)]
    pub criteria_notes: Vec<criteria_note::Model>,
    /// the `links` table (pairs with no table of their own); the other link sources are read from the fields above
    #[serde(default)]
    pub links: Vec<link::Model>,
    /// symptoms, causes and warning signs per condition
    #[serde(default)]
    pub condition_details: Vec<condition_detail::Model>,
    /// which foods go well together and which are better not eaten together
    #[serde(default)]
    pub food_pairs: Vec<food_pair::Model>,
}
