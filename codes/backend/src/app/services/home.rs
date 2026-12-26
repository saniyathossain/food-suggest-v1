//! A page's first paint: what it opens with, and its largest image. On the home page a visitor sees today's food and a member the next
//! meal; a condition opens with a food it is advised to eat. The browser would only learn the picture's URL after the app and its data load,
//! so the server names it in the page head as a preload (services/shell.rs). The srcset and sizes must match the page exactly
//! (frontend: pages/home/{Hero,Dashboard}.tsx, components/kit/{band,cutout,photo}.tsx).
use crate::app::dtos::catalog::{ConditionPickDto, FrontDto, FrontPickDto};
use crate::app::enums::Verdict;
use crate::app::models::{condition, food};
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::catalog::season_of;
use crate::app::services::CatalogIndex;
use crate::app::support::clock::{current_month, day_number};

const COUNTRY: &str = "BD";
const WIDTHS: [u32; 4] = [160, 480, 960, 1600];
/// on a phone the hero is drawn about 300 px wide: "270px" makes a 1.75x screen pick the 480 file, not the 960 one
const CUTOUT_SIZES: &str = "(max-width: 640px) 270px, (max-width: 1024px) calc(100vw - 64px), 600px";
const PICK_SIZES: &str = "(max-width: 640px) 400px, 530px";
/// the opening band of a condition, a food, a recipe and an article (components/kit/band.tsx)
pub const BAND_CUTOUT_SIZES: &str = "(max-width: 767px) 270px, 560px";
pub const BAND_PHOTO_SIZES: &str = "(max-width: 767px) 270px, 1380px";
/// the groups whose foods stand best alone in a condition's band
const FRESH: [&str; 2] = ["fruits", "vegetables"];

fn minutes(time: &str) -> Option<u16> {
    let (hours, minutes) = time.split_once(':')?;
    Some(hours.trim().parse::<u16>().ok()? * 60 + minutes.trim().parse::<u16>().ok()?)
}

/// For how many conditions the catalogue shows now a food has this verdict.
fn count_verdict(snapshot: &CatalogSnapshot, food_id: i32, verdict: Verdict) -> usize {
    let is_live = |id: i32| snapshot.conditions.iter().any(|condition| condition.id == id && condition.active);
    snapshot.rules.iter().filter(|rule| rule.food_id == food_id && rule.verdict == verdict && is_live(rule.condition_id)).count()
}

/// The food the home page opens with on `day`: in season in `month`, with a cut-out, advised for some condition, to be avoided in none.
pub fn pick_of_day(snapshot: &CatalogSnapshot, month: u8, day: i64) -> Option<&food::Model> {
    let worthy: Vec<_> = snapshot
        .foods
        .iter()
        .filter(|food| food.active && food.cutout_media_id.is_some() && season_of(food).contains(&month))
        .filter(|food| count_verdict(snapshot, food.id, Verdict::Recommended) > 0 && count_verdict(snapshot, food.id, Verdict::Avoid) == 0)
        .collect();
    let turn = day.checked_rem_euclid(i64::try_from(worthy.len()).ok()?)?;
    worthy.get(usize::try_from(turn).ok()?).copied()
}

/// Counts and today's food for the first screen.
pub fn front(index: &CatalogIndex) -> FrontDto {
    let snapshot = index.snapshot;
    let month = current_month();
    let pick = pick_of_day(snapshot, month, day_number()).and_then(|food| {
        Some(FrontPickDto {
            slug: food.slug.clone(),
            name: index.text(&food.name),
            cutout: index.food_cutout(food)?,
            helps: count_verdict(snapshot, food.id, Verdict::Recommended),
        })
    });
    FrontDto {
        foods: snapshot.foods.iter().filter(|food| food.active).count(),
        recipes: snapshot.recipes.iter().filter(|recipe| recipe.published).count(),
        in_season: snapshot.foods.iter().filter(|food| food.active && season_of(food).contains(&month)).count(),
        pick,
    }
}

/// The food a condition's page opens with: one it is advised to eat, with a cut-out, fresh ones first; the same one every time, and a
/// different one for most conditions.
pub fn condition_pick(index: &CatalogIndex<'_>, condition: &condition::Model) -> Option<ConditionPickDto> {
    let advised: Vec<&food::Model> = index
        .snapshot
        .rules
        .iter()
        .filter(|rule| rule.condition_id == condition.id && rule.verdict == Verdict::Recommended)
        .filter_map(|rule| index.food(rule.food_id))
        .filter(|food| food.cutout_media_id.is_some())
        .collect();
    let fresh: Vec<&food::Model> = advised.iter().copied().filter(|food| FRESH.contains(&index.category_slug(food.category_id).as_str())).collect();
    let worthy = if fresh.is_empty() { advised } else { fresh };
    let turn = usize::try_from(condition.id).ok()?.checked_rem(worthy.len())?;
    let food = *worthy.get(turn)?;
    Some(ConditionPickDto { slug: food.slug.clone(), name: index.text(&food.name), cutout: index.food_cutout(food)?, category: index.category_slug(food.category_id) })
}

/// `<link rel="preload">` for a library picture (`/media/{id}`) drawn at `sizes`.
pub fn preload_link(url: &str, sizes: &str) -> String {
    let srcset = WIDTHS.iter().map(|width| format!("{url}?w={width} {width}w")).collect::<Vec<_>>().join(", ");
    format!(r#"<link rel="preload" as="image" href="{url}?w=960" imagesrcset="{srcset}" imagesizes="{sizes}" fetchpriority="high" />"#)
}

/// `<link rel="preload">` for a visitor's first picture, or None when no food is worthy this month.
pub fn pick_preload(snapshot: &CatalogSnapshot) -> Option<String> {
    let id = pick_of_day(snapshot, current_month(), day_number())?.cutout_media_id?;
    Some(preload_link(&format!("/media/{id}"), PICK_SIZES))
}

/// `<link rel="preload">` for the next meal's picture at `now` (minute of the day), or None without slots or pictures.
pub fn hero_preload(snapshot: &CatalogSnapshot, now: u16) -> Option<String> {
    let slots: Vec<_> = snapshot.meal_slots.iter().filter(|slot| slot.country_code == COUNTRY).collect();
    let next = slots.iter().find(|slot| minutes(&slot.time_hint).is_some_and(|start| start >= now)).or_else(|| slots.first())?;
    let id = next.cutout_media_id.or(next.media_id)?;
    Some(preload_link(&format!("/media/{id}"), CUTOUT_SIZES))
}

#[cfg(test)]
mod tests {
    use super::{hero_preload, minutes, pick_of_day};
    use crate::app::models::meal_slot;
    use crate::app::repositories::CatalogSnapshot;
    use serde_json::json;

    fn slot(id: i32, time: &str, media: Option<i32>, cutout: Option<i32>) -> meal_slot::Model {
        meal_slot::Model { id, country_code: "BD".to_owned(), slug: format!("s{id}"), name: json!({}), time_hint: time.to_owned(), media_id: media, cutout_media_id: cutout, items: json!([]), sort: id }
    }

    fn snapshot(slots: Vec<meal_slot::Model>) -> CatalogSnapshot {
        let mut snapshot: CatalogSnapshot = serde_json::from_value(json!({
            "countries": [], "conditions": [], "categories": [], "foods": [], "rules": [], "timing": [], "habits": [], "meal_slots": [], "notes": []
        }))
        .expect("empty snapshot");
        snapshot.meal_slots = slots;
        snapshot
    }

    #[test]
    fn times_parse() {
        assert_eq!(minutes("07:30"), Some(450));
        assert_eq!(minutes("late"), None);
    }

    #[test]
    fn preloads_the_next_meal_and_wraps_after_the_last() {
        let data = snapshot(vec![slot(1, "07:30", Some(10), Some(11)), slot(2, "13:30", Some(20), None)]);
        let morning = hero_preload(&data, 8 * 60).expect("lunch is next");
        assert!(morning.contains("/media/20?w=480 480w") && morning.contains("270px"));
        let night = hero_preload(&data, 23 * 60).expect("wraps to breakfast");
        assert!(night.contains("/media/11?w=1600 1600w") && night.contains("270px"));
    }

    #[test]
    fn the_food_of_the_day_is_in_season_advised_and_never_one_to_avoid() {
        let food = |id: i32, season: serde_json::Value, cutout: Option<i32>| json!({ "id": id, "slug": format!("f{id}"), "category_id": 1, "name": {}, "country_code": null, "active": true,
            "media_id": null, "cutout_media_id": cutout, "gi": null, "gi_source_id": null, "subcategory_id": null, "origin": "local", "season": season });
        let rule = |id: i32, food_id: i32, verdict: &str| json!({ "id": id, "condition_id": 1, "food_id": food_id, "verdict": verdict, "reason": {} });
        let condition = json!({ "id": 1, "slug": "c", "name": {}, "summary": {}, "icon": "x", "color": "#000", "sort": 0, "active": true, "media_id": null });
        let data: CatalogSnapshot = serde_json::from_value(json!({
            "countries": [], "conditions": [condition], "categories": [], "timing": [], "habits": [], "meal_slots": [], "notes": [],
            "foods": [food(1, json!([12]), Some(11)), food(2, json!([12]), Some(12)), food(3, json!([12]), Some(13)), food(4, json!([6]), Some(14)), food(5, json!([12]), None)],
            "rules": [rule(1, 1, "recommended"), rule(2, 2, "recommended"), rule(3, 3, "recommended"), rule(4, 3, "avoid"), rule(5, 4, "recommended"), rule(6, 5, "recommended")]
        }))
        .expect("snapshot");
        let on = |month, day| pick_of_day(&data, month, day).map(|found| found.id);
        assert_eq!([on(12, 0), on(12, 1), on(12, 2)], [Some(1), Some(2), Some(1)]);
        assert_eq!(on(6, 9), Some(4));
        assert_eq!(on(3, 0), None);
    }
}
