//! What to eat at a mode's own meals (sehri, iftar, dinner). Each menu lists a few dishes per part of a meal in order of preference;
//! a person gets the first one that suits every condition and allergy they have, by the same food rules as any other meal. What was
//! left out is said with its reason. A pinch of salt or chilli does not rule a dish out: it becomes a tip on the dish.
use crate::app::dtos::fast_menu::{DishBriefDto, DishDto, FastMenuDto, LeftOutDto, MenuMealDto, MenuStepDto, MenuTreatDto};
use crate::app::enums::{Allergen, DishKind, FastMoment, MenuPart, Verdict};
use crate::app::models::{diet_mode, diet_mode_slot, food_rule};
use crate::app::services::catalog::media_url;
use crate::app::services::fast_place::DayTimes;
use crate::app::services::fast_times::Now;
use crate::app::services::{pairs, CatalogIndex, PlanService};
use serde_json::Value;
use std::collections::{BTreeMap, BTreeSet, HashSet};

const MOST_SWAPS: usize = 2;
const MOST_PAIR_NOTES: usize = 2;
const NEXT_MEALS: usize = 3;
/// without a place: by these minutes of the day sehri and iftar are over anywhere in Bangladesh
const SEHRI_OVER: u16 = 6 * 60;
const IFTAR_OVER: u16 = 19 * 60;

/// What one person's conditions and allergies say about every food.
pub struct Verdicts<'snapshot> {
    rules: BTreeMap<i32, Vec<&'snapshot food_rule::Model>>,
    blocked: BTreeMap<i32, Allergen>,
}

impl<'snapshot> Verdicts<'snapshot> {
    pub fn of(index: &CatalogIndex<'snapshot>, condition_ids: &[i32], allergens: &[Allergen]) -> Self {
        Self { rules: PlanService::merged_verdicts(index.snapshot, condition_ids), blocked: PlanService::blocked(index.snapshot, allergens) }
    }

    fn strictest(&self, food_id: i32) -> Option<&'snapshot food_rule::Model> {
        self.rules.get(&food_id).and_then(|rules| rules.first()).copied()
    }
}

/// A food or a recipe that can be served, with the foods in it.
#[derive(Debug, Clone)]
pub struct Dish<'snapshot> {
    pub kind: DishKind,
    pub slug: &'snapshot str,
    name: &'snapshot Value,
    image: Option<i32>,
    cutout: Option<i32>,
    category_id: Option<i32>,
    minutes: Option<i16>,
    /// (food, is it a pinch that can be cut)
    foods: Vec<(i32, bool)>,
}

/// None when the food is switched off or the recipe is not published.
pub fn dish<'snapshot>(index: &CatalogIndex<'snapshot>, food_id: Option<i32>, recipe_id: Option<i32>) -> Option<Dish<'snapshot>> {
    if let Some(food) = food_id.and_then(|id| index.food(id)) {
        return Some(Dish {
            kind: DishKind::Food,
            slug: &food.slug,
            name: &food.name,
            image: food.media_id,
            cutout: food.cutout_media_id,
            category_id: Some(food.category_id),
            minutes: None,
            foods: vec![(food.id, false)],
        });
    }
    let recipe = index.snapshot.recipes.iter().find(|item| item.published && Some(item.id) == recipe_id)?;
    Some(Dish {
        kind: DishKind::Recipe,
        slug: &recipe.slug,
        name: &recipe.title,
        image: recipe.media_id,
        cutout: None,
        category_id: None,
        minutes: Some(recipe.prep_minutes + recipe.cook_minutes),
        foods: index.snapshot.recipe_foods.iter().filter(|row| row.recipe_id == recipe.id).map(|row| (row.food_id, row.seasoning)).collect(),
    })
}

impl Dish<'_> {
    pub fn image(&self) -> Option<String> {
        media_url(self.image)
    }

    pub fn minutes(&self) -> i16 {
        self.minutes.unwrap_or(0)
    }

    pub fn brief(&self, index: &CatalogIndex<'_>) -> DishBriefDto {
        DishBriefDto { kind: self.kind, slug: self.slug.to_owned(), name: index.text(self.name) }
    }

    /// The strictest say over its foods. One recommended ingredient does not make a whole recipe "eat more".
    fn verdict(&self, person: &Verdicts<'_>) -> Verdict {
        if self.foods.iter().any(|(id, _)| person.blocked.contains_key(id)) {
            return Verdict::Avoid;
        }
        let counts = |id: i32, seasoning: bool| person.strictest(id).map(|rule| rule.verdict).filter(|verdict| !(seasoning && *verdict == Verdict::Limit));
        let strictest = self.foods.iter().filter_map(|(id, seasoning)| counts(*id, *seasoning)).max_by_key(|verdict| verdict.strictness());
        match strictest {
            Some(Verdict::Recommended) if self.kind == DishKind::Recipe => Verdict::Allowed,
            Some(verdict) => verdict,
            None => Verdict::Allowed,
        }
    }

    pub fn suits(&self, person: &Verdicts<'_>) -> bool {
        !self.verdict(person).is_restrictive()
    }

    /// Why it does not suit this person.
    pub fn barred(&self, index: &CatalogIndex<'_>, person: &Verdicts<'_>) -> LeftOutDto {
        let verdict = self.verdict(person);
        let allergen = self.foods.iter().find_map(|(id, _)| person.blocked.get(id)).copied();
        let rule = self.foods.iter().filter_map(|(id, _)| person.strictest(*id)).find(|rule| rule.verdict == verdict);
        let condition = rule.filter(|_| allergen.is_none()).and_then(|rule| index.condition(rule.condition_id)).map(|item| index.text(&item.name));
        LeftOutDto { name: index.text(self.name), verdict, condition, allergen }
    }

    fn ease(&self, index: &CatalogIndex<'_>, person: &Verdicts<'_>) -> Vec<String> {
        let pinches = self.foods.iter().filter(|(id, seasoning)| *seasoning && person.strictest(*id).is_some_and(|rule| rule.verdict == Verdict::Limit));
        pinches.filter_map(|(id, _)| index.food(*id)).map(|food| index.text(&food.name)).collect()
    }
}

/// One part of one meal, its dishes in order of preference.
pub struct Part<'snapshot> {
    pub set_no: i16,
    pub part: MenuPart,
    pub dishes: Vec<Dish<'snapshot>>,
}

/// The parts of a meal in every menu, in the order they are eaten.
pub fn parts<'snapshot>(index: &CatalogIndex<'snapshot>, slot_id: i32) -> Vec<Part<'snapshot>> {
    let mut grouped: BTreeMap<(i16, MenuPart), Vec<Dish<'snapshot>>> = BTreeMap::new();
    for row in index.snapshot.mode_dishes.iter().filter(|row| row.slot_id == slot_id) {
        let dishes = grouped.entry((row.set_no, row.part)).or_default();
        dishes.extend(dish(index, row.food_id, row.recipe_id));
    }
    grouped.into_iter().map(|((set_no, part), dishes)| Part { set_no, part, dishes }).collect()
}

pub fn slots<'snapshot>(index: &CatalogIndex<'snapshot>, mode: &diet_mode::Model) -> Vec<&'snapshot diet_mode_slot::Model> {
    index.snapshot.mode_slots.iter().filter(|slot| slot.mode_id == mode.id).collect()
}

fn dish_dto(index: &CatalogIndex<'_>, person: &Verdicts<'_>, part: MenuPart, chosen: &Dish<'_>, others: &[&Dish<'_>]) -> DishDto {
    DishDto {
        brief: chosen.brief(index),
        part,
        image: media_url(chosen.image),
        cutout: media_url(chosen.cutout),
        category: chosen.category_id.map(|id| index.category_slug(id)),
        minutes: chosen.minutes,
        verdict: chosen.verdict(person),
        ease: chosen.ease(index, person),
        swaps: others.iter().take(MOST_SWAPS).map(|dish| dish.brief(index)).collect(),
    }
}

/// One dish for each part. "Go easy" dishes only fill a meal that would otherwise be empty; "avoid" is never served.
fn meal(index: &CatalogIndex<'_>, person: &Verdicts<'_>, slot: &str, parts: &[&Part<'_>]) -> MenuMealDto {
    let mut on_plate: HashSet<&str> = HashSet::new();
    let mut foods: BTreeSet<i32> = BTreeSet::new();
    let (mut dishes, mut left_out) = (Vec::new(), Vec::new());
    for part in parts {
        let suiting: Vec<&Dish<'_>> = part.dishes.iter().filter(|dish| dish.suits(person)).collect();
        if let Some(usual) = part.dishes.first().filter(|dish| !dish.suits(person)) {
            left_out.push(usual.barred(index, person));
        }
        let Some(place) = suiting.iter().position(|dish| !on_plate.contains(dish.slug)) else { continue };
        let chosen = suiting[place];
        on_plate.insert(chosen.slug);
        foods.extend(chosen.foods.iter().filter(|(_, seasoning)| !seasoning).map(|(id, _)| *id));
        let others: Vec<&Dish<'_>> = suiting.iter().copied().filter(|dish| !on_plate.contains(dish.slug)).collect();
        dishes.push(dish_dto(index, person, part.part, chosen, &others));
    }
    if dishes.is_empty() {
        let easy = parts.iter().filter_map(|part| part.dishes.iter().find(|dish| dish.verdict(person) == Verdict::Limit).map(|dish| (part.part, dish)));
        dishes = easy.map(|(part, dish)| dish_dto(index, person, part, dish, &[])).collect();
        left_out.retain(|item| !dishes.iter().any(|dish| dish.brief.name == item.name));
    }
    let mut pair_notes = pairs::for_meal(index, &foods.into_iter().collect::<Vec<_>>());
    pair_notes.truncate(MOST_PAIR_NOTES);
    MenuMealDto { slot: slot.to_owned(), dishes, left_out, pair_notes }
}

fn treats(index: &CatalogIndex<'_>, mode: &diet_mode::Model, person: &Verdicts<'_>) -> Vec<MenuTreatDto> {
    let is_avoided = |id: i32| person.blocked.contains_key(&id) || person.strictest(id).is_some_and(|rule| rule.verdict == Verdict::Avoid);
    index
        .snapshot
        .mode_treats
        .iter()
        .filter(|row| row.mode_id == mode.id && !is_avoided(row.food_id) && !row.judged_as.is_some_and(is_avoided))
        .filter_map(|row| {
            let food = index.food(row.food_id)?;
            let swap = dish(index, row.swap_food_id, row.swap_recipe_id).filter(|dish| dish.suits(person))?;
            Some(MenuTreatDto {
                slug: food.slug.clone(),
                name: index.text(&food.name),
                image: index.food_image(food),
                cutout: index.food_cutout(food),
                category: index.category_slug(food.category_id),
                note: index.text(&row.note),
                swap: swap.brief(index),
            })
        })
        .collect()
}

/// The next meals from a fast's number on, `passed` of whose meals are over. Stops with the last fast.
fn steps(slots: &[String], days: i32, number: i32, passed: usize) -> Vec<MenuStepDto> {
    (number..=days).flat_map(|number| slots.iter().map(move |slot| MenuStepDto { slot: slot.clone(), number })).skip(passed).take(NEXT_MEALS).collect()
}

/// The mode's menus for one person; None when the mode has none.
pub fn build(index: &CatalogIndex<'_>, mode: &diet_mode::Model, condition_ids: &[i32], allergens: &[Allergen]) -> Option<FastMenuDto> {
    let person = Verdicts::of(index, condition_ids, allergens);
    let slots = slots(index, mode);
    let meals: Vec<(&str, Vec<Part<'_>>)> = slots.iter().map(|slot| (slot.slug.as_str(), parts(index, slot.id))).collect();
    let numbers: BTreeSet<i16> = meals.iter().flat_map(|(_, parts)| parts.iter().map(|part| part.set_no)).collect();
    if numbers.is_empty() {
        return None;
    }
    let of_set = |number: i16| {
        let own = meals.iter().map(|(slot, parts)| (slot, parts.iter().filter(|part| part.set_no == number).collect::<Vec<_>>()));
        own.map(|(slot, parts)| meal(index, &person, slot, &parts)).collect::<Vec<_>>()
    };
    let days = i32::try_from(numbers.len()).unwrap_or(1);
    let names: Vec<String> = slots.iter().map(|slot| slot.slug.clone()).collect();
    Some(FastMenuDto { days, sets: numbers.into_iter().map(of_set).collect(), next: steps(&names, days, 1, 0), treats: treats(index, mode, &person) })
}

/// Puts the menus on a season's calendar: how many fasts, and which meals come next. `times` are today's, when a place is known.
pub fn follow(menu: &mut FastMenuDto, days: i32, today: Option<i32>, times: Option<DayTimes>, now: &Now) {
    menu.days = days;
    let Some(names) = menu.sets.first().map(|meals| meals.iter().map(|meal| meal.slot.clone()).collect::<Vec<_>>()) else { return };
    let is_over = |slot: &str| {
        let (time, late) = if slot == FastMoment::Sehri.slot() { (times.map(|row| row.sehri), SEHRI_OVER) } else { (times.map(|row| row.iftar), IFTAR_OVER) };
        time.map_or(now.minute >= late, |time| now.unix >= time)
    };
    // dinner has no end of its own: it is over when the day is
    let passed = [FastMoment::Sehri, FastMoment::Iftar].iter().filter(|moment| today.is_some() && is_over(moment.slot())).count();
    menu.next = steps(&names, days, today.unwrap_or(1), passed);
}

/// Every food in a person's menus, also those inside a recipe, for the checks against their medicines.
pub fn food_slugs(index: &CatalogIndex<'_>, menu: &FastMenuDto) -> HashSet<String> {
    let served = menu.sets.iter().flatten().flat_map(|meal| &meal.dishes);
    let recipes: HashSet<&str> = served.clone().filter(|dish| dish.brief.kind == DishKind::Recipe).map(|dish| dish.brief.slug.as_str()).collect();
    let ids: HashSet<i32> = index.snapshot.recipes.iter().filter(|item| recipes.contains(item.slug.as_str())).map(|item| item.id).collect();
    let inside = index.snapshot.recipe_foods.iter().filter(|row| ids.contains(&row.recipe_id)).filter_map(|row| index.food(row.food_id)).map(|food| food.slug.clone());
    served.filter(|dish| dish.brief.kind == DishKind::Food).map(|dish| dish.brief.slug.clone()).chain(inside).collect()
}
