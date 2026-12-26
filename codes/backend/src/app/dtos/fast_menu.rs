//! What to eat at a fasting mode's meals: the menus as one person sees them, and the admin's side of the same lists.
use crate::app::dtos::pairs::MealPairDto;
use crate::app::enums::{Allergen, DishKind, MenuPart, Verdict};
use serde::{Deserialize, Serialize};
use ts_rs::TS;

/// Enough to name a dish and link to it.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct DishBriefDto {
    pub kind: DishKind,
    pub slug: String,
    pub name: String,
}

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct DishDto {
    #[serde(flatten)]
    #[ts(flatten)]
    pub brief: DishBriefDto,
    pub part: MenuPart,
    pub image: Option<String>,
    pub cutout: Option<String>,
    /// the food's category, for its stand-in picture (None for a recipe)
    pub category: Option<String>,
    /// how long a recipe takes
    pub minutes: Option<i16>,
    pub verdict: Verdict,
    /// salt or chilli in it that this person should go easy on
    pub ease: Vec<String>,
    /// what else suits this person in its place
    pub swaps: Vec<DishBriefDto>,
}

/// The usual dish of a part, left out for this person, and what decided it.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct LeftOutDto {
    pub name: String,
    pub verdict: Verdict,
    /// the condition that decided (None for an allergy)
    pub condition: Option<String>,
    pub allergen: Option<Allergen>,
}

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct MenuMealDto {
    /// the mode's meal: "sehri", "iftar", "dinner"
    pub slot: String,
    pub dishes: Vec<DishDto>,
    pub left_out: Vec<LeftOutDto>,
    pub pair_notes: Vec<MealPairDto>,
}

/// A meal still to come, and of which fast.
#[derive(Debug, Serialize, Clone, PartialEq, Eq, TS)]
#[ts(export)]
pub struct MenuStepDto {
    pub slot: String,
    pub number: i32,
}

/// Fried or sweet: not in a menu, only now and then, with a swap. Left out entirely for a person who should avoid it.
#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct MenuTreatDto {
    pub slug: String,
    pub name: String,
    pub image: Option<String>,
    pub cutout: Option<String>,
    pub category: String,
    pub note: String,
    pub swap: DishBriefDto,
}

#[derive(Debug, Serialize, Clone, TS)]
#[ts(export)]
pub struct FastMenuDto {
    /// how many fasts there are; fast n uses menu (n - 1) % menus + 1
    pub days: i32,
    /// the menus in order, each with the mode's meals
    pub sets: Vec<Vec<MenuMealDto>>,
    /// the next three meals from now
    pub next: Vec<MenuStepDto>,
    pub treats: Vec<MenuTreatDto>,
}

/// Admin: one dish of a menu.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MenuDishAdminDto {
    pub id: i32,
    #[serde(flatten)]
    #[ts(flatten)]
    pub brief: DishBriefDto,
    pub slot: String,
    pub set: i16,
    pub part: MenuPart,
    /// false = the food is switched off or the recipe is not published, so nobody sees it
    pub live: bool,
}

/// Admin: a part of a meal where nobody can be sure of a dish: someone with every condition and allergy finds nothing here.
#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MenuGapDto {
    pub slot: String,
    pub set: i16,
    pub part: MenuPart,
    pub barred: Vec<LeftOutDto>,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MenuSlotDto {
    pub slug: String,
    pub name: String,
}

#[derive(Debug, Serialize, TS)]
#[ts(export)]
pub struct MenuAdminDto {
    pub slots: Vec<MenuSlotDto>,
    pub sets: Vec<i16>,
    /// in order of preference within each part
    pub dishes: Vec<MenuDishAdminDto>,
    pub gaps: Vec<MenuGapDto>,
}

#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct MenuDishInputDto {
    pub slot: String,
    pub set: i16,
    pub part: MenuPart,
    pub kind: DishKind,
    pub slug: String,
}

/// Admin: a dish's new place within its part (0 = the usual dish).
#[derive(Debug, Deserialize, TS)]
#[ts(export)]
pub struct MenuDishMoveDto {
    pub place: u16,
}
