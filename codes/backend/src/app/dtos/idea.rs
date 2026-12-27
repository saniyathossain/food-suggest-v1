//! "What shall I cook today?": what is asked, and the dish that comes of it. What is asked can tell an illness, so it travels in the body, never in
//! an address, and is not kept.
use crate::app::dtos::content::RecipeDto;
use crate::app::dtos::kitchen::{DishAskDto, DishFiguresDto};
use crate::app::enums::{Allergen, Budget, IdeaReason, RecipeKind};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MoodDto {
    pub slug: String,
    pub name: String,
    pub lead: String,
    pub icon: String,
}

/// What can be asked for: the moods, and the meals there are ways of cooking for.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MoodsDto {
    pub moods: Vec<MoodDto>,
    pub kinds: Vec<RecipeKind>,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize, TS)]
#[ts(export)]
#[serde(default)]
pub struct IdeaAskDto {
    /// None = any
    pub mood: Option<String>,
    pub kind: Option<RecipeKind>,
    /// the most time there is, washing and cutting included
    pub minutes: Option<i16>,
    /// 1 to 12; 0 or left out = 2
    pub servings: i16,
    /// slugs; nothing these conditions mark "avoid" goes in
    pub conditions: Vec<String>,
    pub allergens: Vec<Allergen>,
    /// foods that must not be in it
    pub without: Vec<String>,
    /// foods that are at home and come first
    pub have: Vec<String>,
    pub budget: Option<Budget>,
    /// the same seed and the same question give the same dish; None = a new one
    pub seed: Option<u32>,
    /// patterns shown before, latest last: others come first
    pub seen: Vec<String>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct IdeaWhyDto {
    pub reason: IdeaReason,
    pub foods: Vec<String>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct IdeaDto {
    pub seed: u32,
    /// for `seen` of the next question
    pub pattern: String,
    /// a recipe like any other: cook mode takes it
    pub recipe: RecipeDto,
    pub figures: DishFiguresDto,
    /// the same dish for the recipe maker
    pub ask: DishAskDto,
    pub why: Vec<IdeaWhyDto>,
    /// foods in it nobody has judged yet for a chosen condition
    pub without_advice: Vec<String>,
}

/// `idea` None = nothing fits what was asked.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct IdeaAnswerDto {
    pub idea: Option<IdeaDto>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MoodRowDto {
    pub id: i32,
    pub name: String,
    pub active: bool,
    /// switched-on ways of cooking that go with it
    pub patterns: i32,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct PatternRowDto {
    pub id: i32,
    pub title: String,
    pub kind: RecipeKind,
    pub minutes: i16,
    pub active: bool,
    /// how many different dishes it can become
    pub dishes: i32,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct KitchenAdminDto {
    pub moods: Vec<MoodRowDto>,
    pub patterns: Vec<PatternRowDto>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct SwitchDto {
    pub active: bool,
}
