//! What cook mode needs out of a recipe's own words: the times a step names, and the amounts for another number of people. Pure functions
//! over the text the recipe already has, so a recipe corrected by the admin is right here at once, and no time is ever made up.
use crate::app::dtos::content::StepTimerDto;
use crate::app::enums::Locale;
use crate::app::exceptions::AppError;
use crate::app::support::i18n::digits;
use std::ops::RangeInclusive;

const SERVINGS: RangeInclusive<i16> = 1..=20;
/// Shorter than this nobody sets a clock for; longer is not a step at the stove any more.
const TIMER_SECONDS: RangeInclusive<i32> = 20..=12 * 3600;

/// The number of people asked for, when it is one we can cook for.
pub fn servings(asked: Option<i16>, own: i16) -> Result<i16, AppError> {
    match asked {
        Some(number) if !SERVINGS.contains(&number) => Err(AppError::field("servings", &format!("{} to {}", SERVINGS.start(), SERVINGS.end()))),
        Some(number) => Ok(number),
        None => Ok(own.max(1)),
    }
}

fn seconds_in(unit: &str) -> Option<i32> {
    match unit {
        "second" | "seconds" => Some(1),
        "minute" | "minutes" | "min" => Some(60),
        "hour" | "hours" => Some(3600),
        _ => None,
    }
}

fn count_of(word: &str) -> Option<i32> {
    match word {
        "a" | "an" | "one" | "another" => Some(1),
        _ => word.parse().ok(),
    }
}

/// The times named in the English text of one step, in its order: "20-25 minutes", "25 to 30 minutes", "another minute". "Every minute or two" is how
/// often to stir and "a few seconds" is no number, so neither is a timer.
fn times_in(text: &str) -> Vec<(i32, Option<i32>)> {
    let lower = text.to_lowercase();
    let words: Vec<&str> = lower.split(|letter: char| !letter.is_ascii_alphanumeric()).filter(|word| !word.is_empty()).collect();
    let mut found = Vec::new();
    for (at, unit) in words.iter().enumerate() {
        let Some(size) = seconds_in(unit) else { continue };
        let before = |steps: usize| at.checked_sub(steps).and_then(|place| words.get(place)).copied().unwrap_or_default();
        let Some(last) = count_of(before(1)) else { continue };
        let skipped = if before(2) == "to" { 3 } else { 2 };
        let first = before(skipped).parse::<i32>().ok().filter(|first| *first < last);
        let time = first.map_or((last * size, None), |first| (first * size, Some(last * size)));
        if TIMER_SECONDS.contains(&time.0) {
            found.push(time);
        }
    }
    found
}

/// Every timer of a recipe. `steps` are the English texts; `step` counts from 0.
pub fn timers<'text>(steps: impl Iterator<Item = &'text str>) -> Vec<StepTimerDto> {
    steps
        .enumerate()
        .flat_map(|(at, text)| times_in(text).into_iter().map(move |(seconds, most_seconds)| StepTimerDto { step: i16::try_from(at).unwrap_or(i16::MAX), seconds, most_seconds }))
        .collect()
}

/// A number as written, and where the text goes on after it.
struct Written<'text> {
    value: f64,
    rest: &'text str,
}

fn digit(letter: char) -> Option<u32> {
    letter.to_digit(10).or_else(|| u32::from(letter).checked_sub(0x09E6).filter(|value| *value < 10))
}

/// Whole number or decimal at the start of the text.
fn plain(text: &str) -> Option<Written<'_>> {
    let end = text.find(|letter: char| digit(letter).is_none() && letter != '.').unwrap_or(text.len());
    let end = text[..end].trim_end_matches('.').len();
    let ascii: String = text[..end].chars().map(|letter| digit(letter).and_then(|value| char::from_digit(value, 10)).unwrap_or(letter)).collect();
    ascii.parse().ok().map(|value| Written { value, rest: &text[end..] })
}

/// "2", "1.25", "1/2" or "2 1/2" at the start of the text.
fn number(text: &str) -> Option<Written<'_>> {
    let first = plain(text)?;
    if let Some(below) = first.rest.strip_prefix('/').and_then(plain).filter(|below| below.value > 0.0) {
        return Some(Written { value: first.value / below.value, rest: below.rest });
    }
    let mixed = first.rest.strip_prefix(' ').and_then(plain).and_then(|top| {
        let below = top.rest.strip_prefix('/').and_then(plain).filter(|below| below.value > 0.0)?;
        Some(Written { value: first.value + top.value / below.value, rest: below.rest })
    });
    Some(mixed.unwrap_or(first))
}

const FRACTIONS: [(f64, &str); 7] = [(0.0, ""), (0.125, "1/8"), (0.25, "1/4"), (1.0 / 3.0, "1/3"), (0.5, "1/2"), (2.0 / 3.0, "2/3"), (0.75, "3/4")];

/// As a cook writes it: 1 1/2 and not 1.5; by the piece from ten on.
fn by_the_spoon(value: f64) -> String {
    if value >= 10.0 {
        return format!("{value:.0}");
    }
    let (whole, part) = (value.floor(), value.fract());
    let far = |fraction: f64| (part - fraction).abs();
    let (near, name) = FRACTIONS.into_iter().min_by(|first, second| far(first.0).total_cmp(&far(second.0))).unwrap_or((0.0, ""));
    if far(1.0) < far(near) {
        return format!("{:.0}", whole + 1.0);
    }
    match (whole > 0.0, name.is_empty()) {
        (true, true) => format!("{whole:.0}"),
        (true, false) => format!("{whole:.0} {name}"),
        (false, true) => "1/8".to_owned(),
        (false, false) => name.to_owned(),
    }
}

/// Grams and millilitres, as exact as a kitchen scale is read.
fn by_the_scale(value: f64) -> String {
    let step = if value >= 50.0 { 5.0 } else { 1.0 };
    format!("{:.0}", ((value / step).round() * step).max(1.0))
}

fn by_the_litre(value: f64) -> String {
    format!("{value:.2}").trim_end_matches('0').trim_end_matches('.').to_owned()
}

fn starts_with_any(text: &str, units: &[&str]) -> bool {
    units.iter().any(|unit| text.strip_prefix(unit).is_some_and(|rest| !rest.starts_with(|letter: char| letter.is_ascii_alphabetic())))
}

fn scaled(value: f64, rest: &str, factor: f64) -> String {
    let unit = rest.trim_start();
    if starts_with_any(unit, &["cm", "সেমি"]) {
        // how thick a slice is does not grow with the pot
        return by_the_litre(value);
    }
    if starts_with_any(unit, &["g", "ml", "গ্রাম", "মিলি"]) {
        return by_the_scale(value * factor);
    }
    if starts_with_any(unit, &["litre", "litres", "লিটার"]) {
        return by_the_litre(value * factor);
    }
    by_the_spoon(value * factor)
}

/// Bangla has words for the halves.
const HALVES: [(&str, f64); 3] = [("আড়াই", 2.5), ("আড়াই", 2.5), ("দেড়", 1.5)];

/// An amount for `factor` times as many people: every number in it grows, the words stay.
pub fn amount(text: &str, factor: f64, locale: Locale) -> String {
    if (factor - 1.0).abs() < f64::EPSILON {
        return text.to_owned();
    }
    let mut done = String::with_capacity(text.len() + 8);
    let mut left = text;
    while let Some(letter) = left.chars().next() {
        let word = HALVES.iter().find_map(|(word, value)| left.strip_prefix(word).map(|rest| Written { value: *value, rest }));
        if let Some(found) = word.or_else(|| number(left)) {
            done.push_str(&scaled(found.value, found.rest, factor));
            left = found.rest;
        } else {
            done.push(letter);
            left = &left[letter.len_utf8()..];
        }
    }
    digits(&done, locale)
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::Value;

    fn times(text: &str) -> Vec<(i32, Option<i32>)> {
        times_in(text)
    }

    #[test]
    fn a_step_gives_the_times_it_names() {
        assert_eq!(times("Lower the heat, cover and simmer for 20 minutes."), [(1200, None)]);
        assert_eq!(times("Boil for 20-25 minutes until soft."), [(1200, Some(1500))]);
        assert_eq!(times("Boil for 25 to 30 minutes until soft."), [(1500, Some(1800))]);
        assert_eq!(times("Whisk for about 30 seconds."), [(30, None)]);
        assert_eq!(times("Leave it overnight, or for at least 3 hours."), [(10800, None)]);
        assert_eq!(times("Fold in half, cook another minute until set."), [(60, None)]);
        assert_eq!(times("Boil hard for the first 10 minutes, then simmer 30-40 minutes (or pressure cook 20-25 minutes)."), [(600, None), (1800, Some(2400)), (1200, Some(1500))]);
    }

    #[test]
    fn how_often_to_stir_is_no_timer() {
        assert_eq!(times("Cook for 8-10 minutes, stirring only every minute or two."), [(480, Some(600))]);
        assert!(times("Let it crackle for a few seconds.").is_empty());
        assert!(times("Mince the garlic and add 2 cups of water.").is_empty());
        assert!(times("Stir for 5 seconds.").is_empty());
    }

    #[test]
    fn amounts_grow_with_the_table() {
        let en = |text: &str, factor: f64| amount(text, factor, Locale::En);
        assert_eq!(en("1/2 cup (100 g)", 2.0), "1 cup (200 g)");
        assert_eq!(en("2 1/2 cups (600 ml)", 2.0), "5 cups (1200 ml)");
        assert_eq!(en("1 teaspoon", 1.5), "1 1/2 teaspoon");
        assert_eq!(en("2-3", 2.0), "4-6");
        assert_eq!(en("5 cups (1.25 litres)", 2.0), "10 cups (2.5 litres)");
        assert_eq!(en("1 cup", 1.0 / 3.0), "1/3 cup");
        assert_eq!(en("1 small piece (1 cm)", 2.0), "2 small piece (1 cm)");
        assert_eq!(en("to taste", 3.0), "to taste");
        assert_eq!(en("1 cup (45 g)", 0.5), "1/2 cup (23 g)");
        assert_eq!(en("4 garlic", 2.0), "8 garlic");
    }

    #[test]
    fn amounts_grow_in_bangla_too() {
        let bn = |text: &str, factor: f64| amount(text, factor, Locale::Bn);
        assert_eq!(bn("১/২ কাপ (১০০ গ্রাম)", 2.0), "১ কাপ (২০০ গ্রাম)");
        assert_eq!(bn("আড়াই কাপ (৬০০ মিলি)", 2.0), "৫ কাপ (১২০০ মিলি)");
        assert_eq!(bn("২-৩টি", 2.0), "৪-৬টি");
        assert_eq!(bn("এক চিমটি", 2.0), "এক চিমটি");
        assert_eq!(bn("৫ কাপ (১.২ লিটার)", 0.5), "২ ১/২ কাপ (০.৬ লিটার)");
    }

    #[test]
    fn as_many_as_the_recipe_says_changes_nothing() {
        assert_eq!(amount("2 1/2 cups", 1.0, Locale::En), "2 1/2 cups");
        assert_eq!(servings(None, 4).ok(), Some(4));
        assert_eq!(servings(Some(6), 4).ok(), Some(6));
        assert!(servings(Some(0), 4).is_err());
        assert!(servings(Some(21), 4).is_err());
    }

    /// The recipes we ship say the same minutes in both languages, or a timer would contradict the text above it.
    #[test]
    fn both_languages_name_the_same_minutes() {
        for text in [include_str!("../../../database/seeders/recipes.json"), include_str!("../../../database/seeders/recipes_more.json"), include_str!("../../../database/seeders/recipes_ramadan.json")] {
            let data: Value = serde_json::from_str(text).expect("a seed file");
            let rows = data.as_array().or_else(|| data.get("recipes").and_then(Value::as_array)).expect("a list of recipes");
            for step in rows.iter().filter_map(|row| row.get("steps").and_then(Value::as_array)).flatten() {
                let say = |lang: &str| step.get(lang).and_then(Value::as_str).unwrap_or_default();
                let bangla: String = say("bn").chars().map(|letter| digit(letter).and_then(|value| char::from_digit(value, 10)).unwrap_or(letter)).collect();
                for (seconds, most) in times_in(say("en")) {
                    let size = if seconds < 60 { 1 } else if seconds < 3600 || seconds % 3600 != 0 { 60 } else { 3600 };
                    for value in [Some(seconds), most].into_iter().flatten().map(|value| value / size) {
                        assert!(value == 1 || bangla.contains(&value.to_string()), "{} / {}", say("en"), say("bn"));
                    }
                }
            }
        }
    }
}
