//! Which pattern and which foods: what may not go in is out, the rest is weighed, and the seed decides among them.
use super::shapes::{Pattern, Slot};
use crate::app::dtos::idea::IdeaAskDto;
use crate::app::enums::{Budget, Verdict};
use crate::app::models::{dish_food, food};
use crate::app::services::catalog::season_of;
use crate::app::services::CatalogIndex;
use std::collections::{HashMap, HashSet};

/// A small generator with a fixed sequence (SplitMix64): the same seed gives the same dish on every version of the server.
pub struct Dice(u64);

impl Dice {
    pub fn new(seed: u32) -> Self {
        Self(u64::from(seed))
    }

    /// 0 up to, not including, 1
    fn roll(&mut self) -> f64 {
        self.0 = self.0.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut value = self.0;
        value = (value ^ (value >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        value = (value ^ (value >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        value ^= value >> 31;
        f64::from(u32::try_from(value >> 32).unwrap_or_default()) / 4_294_967_296.0
    }

    /// One of them; what weighs more comes more often.
    pub fn choose<Item>(&mut self, items: Vec<(Item, f64)>) -> Option<Item> {
        let total: f64 = items.iter().map(|(_, weight)| weight).sum();
        let mut left = self.roll() * total;
        let mut last = None;
        for (item, weight) in items {
            left -= weight;
            last = Some(item);
            if left < 0.0 {
                break;
            }
        }
        last
    }
}

/// What was asked, looked up once.
pub struct Wishes<'a> {
    index: &'a CatalogIndex<'a>,
    ask: &'a IdeaAskDto,
    month: u8,
    verdicts: HashMap<i32, Vec<Verdict>>,
    out: HashSet<i32>,
}

/// A food that may stand in the dish.
#[derive(Clone, Copy)]
pub struct Choice<'a> {
    pub food: &'a food::Model,
    pub kitchen: &'a dish_food::Model,
}

const IN_SEASON: f64 = 2.0;
const OUT_OF_SEASON: f64 = 0.35;
const AT_HOME: f64 = 12.0;
const ADVISED: f64 = 2.2;
const LIMITED: f64 = 0.25;
const SEEN: f64 = 0.03;
/// For a pattern when no mood was named.
const ANY_MOOD: i32 = 3;

impl<'a> Wishes<'a> {
    pub fn new(index: &'a CatalogIndex<'a>, ask: &'a IdeaAskDto, month: u8) -> Self {
        let snapshot = index.snapshot;
        let conditions: HashSet<i32> = ask.conditions.iter().filter_map(|slug| index.condition_by_slug(slug)).map(|item| item.id).collect();
        let mut verdicts: HashMap<i32, Vec<Verdict>> = HashMap::new();
        for rule in snapshot.rules.iter().filter(|rule| conditions.contains(&rule.condition_id)) {
            verdicts.entry(rule.food_id).or_default().push(rule.verdict);
        }
        let avoided = verdicts.iter().filter(|(_, found)| found.contains(&Verdict::Avoid)).map(|(id, _)| *id);
        let allergic = snapshot.food_allergens.iter().filter(|row| ask.allergens.contains(&row.allergen)).map(|row| row.food_id);
        let unwanted = ask.without.iter().filter_map(|slug| index.food_by_slug(slug)).map(|item| item.id);
        let out = avoided.chain(allergic).chain(unwanted).collect();
        Self { index, ask, month, verdicts, out }
    }

    /// Nothing against it. A food the catalogue does not know (water) is always fine.
    pub fn may_use(&self, slug: Option<&str>) -> bool {
        let Some(slug) = slug else { return true };
        self.index.food_by_slug(slug).is_some_and(|item| !self.out.contains(&item.id))
    }

    pub fn is_at_home(&self, item: &food::Model) -> bool {
        self.ask.have.contains(&item.slug)
    }

    pub fn is_advised(&self, item: &food::Model) -> bool {
        self.verdicts.get(&item.id).is_some_and(|found| found.contains(&Verdict::Recommended))
    }

    pub fn has_no_advice(&self, item: &food::Model) -> bool {
        !self.ask.conditions.is_empty() && !self.verdicts.contains_key(&item.id)
    }

    /// None = there all year, or nobody wrote it down.
    pub fn is_in_season(&self, item: &food::Model) -> Option<bool> {
        let months = season_of(item);
        (!months.is_empty() && months.len() < 12).then(|| months.contains(&self.month))
    }

    fn weight_of(&self, item: &food::Model) -> f64 {
        let season = self.is_in_season(item).map_or(1.0, |is_in| if is_in { IN_SEASON } else { OUT_OF_SEASON });
        let home = if self.is_at_home(item) { AT_HOME } else { 1.0 };
        let advice = if self.verdicts.get(&item.id).is_some_and(|found| found.contains(&Verdict::Limit)) { LIMITED } else if self.is_advised(item) { ADVISED } else { 1.0 };
        let price = match (self.ask.budget, item.cost_band) {
            (Some(Budget::Low), Some(3)) => 0.05,
            (Some(Budget::Low), Some(2)) => 0.4,
            _ => 1.0,
        };
        season * home * advice * price
    }

    fn choices(&self, slot: &Slot) -> Vec<Choice<'a>> {
        let find = |slug: &String| {
            let item = self.index.food_by_slug(slug).filter(|item| !self.out.contains(&item.id))?;
            let kitchen = self.index.snapshot.dish_foods.iter().find(|row| row.food_id == item.id)?;
            Some(Choice { food: item, kitchen })
        };
        slot.foods.iter().filter_map(find).collect()
    }

    /// How well a pattern goes with what was asked; None = it cannot be cooked.
    fn pattern_weight(&self, pattern: &Pattern<'a>) -> Option<f64> {
        let mood = match &self.ask.mood {
            Some(mood) => *pattern.moods.get(mood)?,
            None => ANY_MOOD,
        };
        let is_wanted = self.ask.kind.is_none_or(|kind| kind == pattern.model.kind) && self.ask.minutes.is_none_or(|most| pattern.minutes() <= most);
        let has_staples = pattern.pantry.iter().all(|staple| staple.can_leave || self.may_use(staple.food.as_deref()));
        if !is_wanted || !has_staples {
            return None;
        }
        let mut weight = f64::from(mood * mood);
        for slot in &pattern.slots {
            let choices = self.choices(slot);
            // what is at home, and what is advised, pulls its pattern forward too
            weight *= choices.iter().map(|choice| self.weight_of(choice.food)).reduce(f64::max)?.clamp(0.1, 6.0);
        }
        Some(if self.ask.seen.contains(&pattern.model.slug) { weight * SEEN } else { weight })
    }

    fn fill(&self, pattern: &Pattern<'a>, dice: &mut Dice) -> Option<Vec<Choice<'a>>> {
        let mut chosen: Vec<Choice<'a>> = Vec::new();
        for slot in &pattern.slots {
            let free = self.choices(slot).into_iter().filter(|choice| chosen.iter().all(|other| other.food.id != choice.food.id));
            chosen.push(dice.choose(free.map(|choice| (choice, self.weight_of(choice.food))).collect())?);
        }
        Some(chosen)
    }

    /// A pattern and a food for each of its places, in their order.
    pub fn pick(&self, patterns: Vec<Pattern<'a>>, seed: u32) -> Option<(Pattern<'a>, Vec<Choice<'a>>)> {
        let mut dice = Dice::new(seed);
        let mut open: Vec<(Pattern<'a>, f64)> = patterns.into_iter().filter_map(|pattern| self.pattern_weight(&pattern).map(|weight| (pattern, weight))).collect();
        while !open.is_empty() {
            let at = dice.choose(open.iter().enumerate().map(|(at, (_, weight))| (at, *weight)).collect())?;
            let (pattern, _) = open.swap_remove(at);
            // two places can want the only food that is left
            if let Some(chosen) = self.fill(&pattern, &mut dice) {
                return Some((pattern, chosen));
            }
        }
        None
    }
}
