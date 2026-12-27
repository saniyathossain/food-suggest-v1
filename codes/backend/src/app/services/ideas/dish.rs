//! Writes the picked dish down as a recipe: names in the text, amounts, and the same dish for the calorie count.
use super::pick::{Choice, Wishes};
use super::shapes::{Pattern, Slot, Staple, PEOPLE};
use crate::app::dtos::kitchen::{DishAskDto, DishPartAskDto};
use crate::app::enums::Locale;
use crate::app::models::recipe;
use crate::app::support::i18n::{digits, pick};
use serde_json::{json, Value};

/// Weighed amounts are written in steps of so many grams.
const ROUND_G: f32 = 5.0;
const LOCALES: [Locale; 2] = [Locale::En, Locale::Bn];

/// A sentence begins with a capital, whatever name stands there.
fn begun(text: &str) -> String {
    let mut letters = text.chars();
    letters.next().map(|first| first.to_uppercase().chain(letters).collect()).unwrap_or_default()
}

/// `text` in both languages with the foods' names in its places.
pub fn named(text: &Value, slots: &[Slot], chosen: &[Choice<'_>]) -> Value {
    let said = LOCALES.map(|locale| {
        let filled = slots.iter().zip(chosen).fold(pick(text, locale), |text, (slot, choice)| text.replace(&format!("{{{}}}", slot.key), &pick(&choice.kitchen.name, locale)));
        begun(&filled)
    });
    json!({ "en": said[0], "bn": said[1] })
}

fn all_named(texts: &Value, slots: &[Slot], chosen: &[Choice<'_>]) -> Value {
    texts.as_array().into_iter().flatten().map(|text| named(text, slots, chosen)).collect()
}

/// Grams for `people`, in whole pieces where it comes in pieces.
fn weight(choice: &Choice<'_>, slot: &Slot, people: i16) -> f32 {
    let step = choice.kitchen.piece.map_or(ROUND_G, f32::from);
    let grams = f32::from(choice.kitchen.grams) * slot.share * f32::from(people);
    (grams / step).round().max(1.0) * step
}

fn amount_of(choice: &Choice<'_>, slot: &Slot) -> Value {
    let grams = weight(choice, slot, PEOPLE);
    let number = choice.kitchen.piece.map_or(grams, |piece| grams / f32::from(piece));
    let written = |locale| digits(&format!("{number:.0}"), locale);
    match choice.kitchen.piece {
        Some(_) => json!({ "en": written(Locale::En), "bn": format!("{}টি", written(Locale::Bn)) }),
        None => json!({ "en": format!("{} g", written(Locale::En)), "bn": format!("{} গ্রাম", written(Locale::Bn)) }),
    }
}

/// The staples that go in: those the dish works without are left out when something is against them.
fn staples<'p>(pattern: &'p Pattern<'_>, wishes: &'p Wishes<'_>) -> impl Iterator<Item = &'p Staple> {
    pattern.pantry.iter().filter(|staple| wishes.may_use(staple.food.as_deref()))
}

/// The dish as a recipe for two, so that everything that reads recipes reads it too.
pub fn recipe_of(pattern: &Pattern<'_>, chosen: &[Choice<'_>], wishes: &Wishes<'_>) -> recipe::Model {
    let model = pattern.model;
    let mains = pattern.slots.iter().zip(chosen).map(|(slot, choice)| json!({ "food": choice.food.slug, "item": choice.kitchen.name, "amount": amount_of(choice, slot) }));
    let rest = staples(pattern, wishes).map(|staple| json!({ "food": staple.food, "item": staple.item, "amount": staple.amount }));
    recipe::Model {
        id: 0,
        slug: "idea".to_owned(),
        kind: model.kind,
        title: named(&model.title, &pattern.slots, chosen),
        summary: named(&model.summary, &pattern.slots, chosen),
        prep_minutes: model.prep_minutes,
        cook_minutes: model.cook_minutes,
        servings: PEOPLE,
        difficulty: model.difficulty,
        ingredients: mains.chain(rest).collect(),
        steps: all_named(&model.steps, &pattern.slots, chosen),
        tips: all_named(&model.tips, &pattern.slots, chosen),
        media_id: None,
        video_url: None,
        video_channel: None,
        published: false,
        publish_on: None,
        sort: 0,
    }
}

fn whole_grams(grams: f32) -> i16 {
    // the largest dish (12 people) stays far below what an i16 holds
    #[allow(clippy::cast_possible_truncation)]
    let rounded = grams.round().clamp(1.0, 5000.0) as i16;
    rounded
}

/// Two lines of a recipe can be one food in the table (ginger and garlic): then it is weighed once, for both.
fn with_part(mut parts: Vec<DishPartAskDto>, part: DishPartAskDto) -> Vec<DishPartAskDto> {
    match parts.iter_mut().find(|known| known.food == part.food) {
        Some(known) => known.grams = known.grams.saturating_add(part.grams),
        None => parts.push(part),
    }
    parts
}

/// The same dish for `people`, in the forms the figures are for.
pub fn ask_of(pattern: &Pattern<'_>, chosen: &[Choice<'_>], wishes: &Wishes<'_>, people: i16) -> DishAskDto {
    let mains = pattern.slots.iter().zip(chosen).map(|(slot, choice)| DishPartAskDto {
        food: choice.food.slug.clone(),
        form: choice.kitchen.form.clone(),
        grams: whole_grams(weight(choice, slot, people) * choice.kitchen.counted),
    });
    let rest = staples(pattern, wishes).filter_map(|staple| {
        let grams = f32::from(staple.grams?) * f32::from(people) / f32::from(PEOPLE);
        Some(DishPartAskDto { food: staple.food.clone()?, form: staple.form.clone(), grams: whole_grams(grams) })
    });
    DishAskDto { servings: people, parts: mains.chain(rest).fold(Vec::new(), with_part) }
}
