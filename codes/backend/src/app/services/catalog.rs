use crate::app::dtos::catalog::{
    BootstrapDto, CategoryDto, ConditionDetailDto, ConditionSummaryDto, CountryDto, DetailGroupDto, FoodBoardDto, FoodItemDto,
    FoodConditionVerdictDto, SearchIndexDto, SearchMedicineDto, FoodDetailDto, FoodSearchDto, FoodSwapDto, FoodVerdictDto, HabitDto,
    MealSlotBriefDto, SourceDto, TimingDto, VerdictCounts, WebCountingDto,
};
use crate::app::enums::{AgeGroup, Allergen, DetailKind, Gender, Locale, Verdict};
use crate::app::exceptions::AppError;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::{content, diet_mode, home, pairs, preparation, CatalogIndex};
use crate::app::support::clock::current_month;
use crate::app::support::i18n::matches;
use crate::app::support::spelling;

pub struct CatalogService;

/// Months (1-12) a food is typically in season; empty when not seasonal.
pub fn season_of(food: &crate::app::models::food::Model) -> Vec<u8> {
    food.season
        .as_ref()
        .and_then(|value| value.as_array())
        .map(|items| items.iter().filter_map(serde_json::Value::as_u64).filter_map(|month| u8::try_from(month).ok()).collect())
        .unwrap_or_default()
}

/// Public URL of a media library item (served and resized by `/media/{id}?w=`).
pub fn media_url(media_id: Option<i32>) -> Option<String> {
    media_id.map(|id| format!("/media/{id}"))
}

/// the whole catalogue fits, with room to grow; a query narrows it
const SEARCH_LIMIT: usize = 1000;

impl CatalogService {
    /// The first call of the web app: everything the home screen needs, nothing more.
    pub fn bootstrap(snapshot: &CatalogSnapshot, locale: Locale, can_mail: bool, counting: WebCountingDto) -> BootstrapDto {
        let index = CatalogIndex::new(snapshot, locale);
        BootstrapDto {
            can_mail,
            counting,
            locale,
            countries: snapshot
                .countries
                .iter()
                .filter(|item| item.active)
                .map(|item| CountryDto { code: item.code.clone(), name: index.text(&item.name) })
                .collect(),
            conditions: snapshot
                .conditions
                .iter()
                .filter(|item| item.active)
                .map(|item| ConditionSummaryDto {
                    tag: index.tag(item),
                    image: media_url(item.media_id),
                    summary: index.text(&item.summary),
                    counts: Self::counts(snapshot, item.id),
                })
                .collect(),
            categories: snapshot
                .categories
                .iter()
                .map(|item| CategoryDto { slug: item.slug.clone(), name: index.text(&item.name), image: media_url(item.media_id) })
                .collect(),
            meal_slots: snapshot
                .meal_slots
                .iter()
                .map(|item| MealSlotBriefDto {
                    country: item.country_code.clone(),
                    slug: item.slug.clone(),
                    name: index.text(&item.name),
                    time: item.time_hint.clone(),
                    image: media_url(item.media_id),
                    cutout: media_url(item.cutout_media_id),
                })
                .collect(),
            modes: diet_mode::active(&index),
            subcategories: snapshot.subcategories.iter().filter_map(|sub| index.subcategory(Some(sub.id))).collect(),
            age_groups: AgeGroup::ALL,
            genders: Gender::ALL,
            verdicts: Verdict::ALL,
            allergens: Allergen::ALL,
            front: home::front(&index),
        }
    }

    fn counts(snapshot: &CatalogSnapshot, condition_id: i32) -> VerdictCounts {
        let mut counts = VerdictCounts::default();
        for rule in snapshot.rules.iter().filter(|rule| rule.condition_id == condition_id) {
            match rule.verdict {
                Verdict::Avoid => counts.avoid += 1,
                Verdict::Limit => counts.limit += 1,
                Verdict::Allowed => counts.ok += 1,
                Verdict::Recommended => counts.recommended += 1,
            }
        }
        counts
    }

    pub fn condition(snapshot: &CatalogSnapshot, slug: &str, locale: Locale) -> Result<ConditionDetailDto, AppError> {
        let index = CatalogIndex::new(snapshot, locale);
        let model = index.condition_by_slug(slug).ok_or(AppError::NotFound("condition"))?;
        let mut foods = FoodBoardDto::default();
        for rule in snapshot.rules.iter().filter(|rule| rule.condition_id == model.id) {
            let Some(food) = index.food(rule.food_id) else { continue };
            foods.push(
                rule.verdict,
                FoodItemDto {
                    slug: food.slug.clone(),
                    name: index.text(&food.name),
                    image: index.food_image(food),
                    cutout: index.food_cutout(food),
                    category: index.category_slug(food.category_id),
                    reason: index.text(&rule.reason),
                },
            );
        }
        Ok(ConditionDetailDto {
            tag: index.tag(model),
            image: media_url(model.media_id),
            pick: home::condition_pick(&index, model),
            summary: index.text(&model.summary),
            foods,
            timing: Self::timing_for(&index, &[model.id], None),
            habits: Self::habits_for(&index, &[model.id], false),
            sources: Self::sources_for(&index, &[model.id]),
            details: Self::details_for(&index, model.id),
        })
    }

    /// A condition's detail lines grouped by part, in the page's order; a part with no lines is left out.
    pub fn details_for(index: &CatalogIndex<'_>, condition_id: i32) -> Vec<DetailGroupDto> {
        let mut rows: Vec<_> = index.snapshot.condition_details.iter().filter(|row| row.condition_id == condition_id).collect();
        rows.sort_by_key(|row| row.sort);
        DetailKind::ALL
            .iter()
            .filter_map(|kind| {
                let items: Vec<String> = rows.iter().filter(|row| row.kind == *kind).map(|row| index.text(&row.text)).filter(|text| !text.is_empty()).collect();
                (!items.is_empty()).then_some(DetailGroupDto { kind: *kind, items })
            })
            .collect()
    }

    /// Timing rules for the given conditions plus general ones (no condition), optionally per country.
    pub fn timing_for(index: &CatalogIndex<'_>, condition_ids: &[i32], country: Option<&str>) -> Vec<TimingDto> {
        index
            .snapshot
            .timing
            .iter()
            .filter(|rule| rule.condition_id.is_none_or(|id| condition_ids.contains(&id)))
            .filter(|rule| country.is_none() || rule.country_code.is_none() || rule.country_code.as_deref() == country)
            .filter(|rule| country.is_some() || rule.condition_id.is_some())
            .map(|rule| TimingDto {
                kind: rule.kind,
                time: rule.time_hint.clone(),
                title: index.text(&rule.title),
                detail: index.text(&rule.detail),
                condition: index.tag_for(rule.condition_id),
            })
            .collect()
    }

    pub fn habits_for(index: &CatalogIndex<'_>, condition_ids: &[i32], include_general: bool) -> Vec<HabitDto> {
        index
            .snapshot
            .habits
            .iter()
            .filter(|habit| habit.condition_id.map_or(include_general, |id| condition_ids.contains(&id)))
            .map(|habit| HabitDto {
                icon: habit.icon.clone(),
                title: index.text(&habit.title),
                detail: index.text(&habit.detail),
                condition: index.tag_for(habit.condition_id),
            })
            .collect()
    }

    /// Habits (of live conditions, and the general ones) and medicine generics for the in-app search.
    pub fn search_index(snapshot: &CatalogSnapshot, locale: Locale, level: i32) -> SearchIndexDto {
        let index = CatalogIndex::new(snapshot, locale);
        let live: Vec<i32> = snapshot.conditions.iter().filter(|item| item.active).map(|item| item.id).collect();
        // -1 is unlimited: the widest reach
        let level = if level < 0 { 3 } else { level.clamp(1, 3) };
        SearchIndexDto {
            level,
            habits: if level >= 2 { Self::habits_for(&index, &live, true) } else { Vec::new() },
            medicines: if level < 3 { Vec::new() } else { snapshot.generics.iter().filter(|item| item.active).map(|item| SearchMedicineDto { slug: item.slug.clone(), name: item.name.clone(), group: index.text(&item.group_name) }).collect() },
        }
    }

    /// One food: its verdict for every condition (strictest first), the meals that suggest it, healthier swaps from the
    /// same category (recommended by at least one condition, not avoided by any), and the sources behind those verdicts.
    pub fn food(snapshot: &CatalogSnapshot, slug: &str, locale: Locale) -> Result<FoodDetailDto, AppError> {
        let index = CatalogIndex::new(snapshot, locale);
        let food = index.food_by_slug(slug).ok_or(AppError::NotFound("food"))?;
        let mut verdicts: Vec<FoodConditionVerdictDto> = snapshot
            .rules
            .iter()
            .filter(|rule| rule.food_id == food.id)
            .filter_map(|rule| {
                index.condition(rule.condition_id).map(|condition| FoodConditionVerdictDto {
                    condition: index.tag(condition),
                    verdict: rule.verdict,
                    reason: index.text(&rule.reason),
                    rule_id: rule.id,
                    source: index.rule_source(rule),
                    reviewed_on: rule.reviewed_on.clone(),
                })
            })
            .collect();
        verdicts.sort_by_key(|entry| std::cmp::Reverse(entry.verdict.strictness()));
        let condition_ids: Vec<i32> =
            snapshot.rules.iter().filter(|rule| rule.food_id == food.id).map(|rule| rule.condition_id).collect();
        let category = snapshot.categories.iter().find(|item| item.id == food.category_id);
        Ok(FoodDetailDto {
            slug: food.slug.clone(),
            name: index.text(&food.name),
            image: index.food_image(food),
            cutout: index.food_cutout(food),
            origin: food.origin,
            season: season_of(food),
            in_season: season_of(food).contains(&current_month()),
            age_from_months: food.age_from_months,
            photos: preparation::photos_of(&index, food),
            variants: preparation::variants_of(&index, food),
            glycemic: preparation::food_glycemic(&index, food),
            best_way: preparation::best_way(&index, food.id).map(|variant| variant.slug.clone()),
            category: CategoryDto {
                slug: category.map(|item| item.slug.clone()).unwrap_or_default(),
                name: category.map(|item| index.text(&item.name)).unwrap_or_default(),
                image: category.and_then(|item| media_url(item.media_id)),
            },
            subcategory: index.subcategory(food.subcategory_id),
            recipes: content::search(&index, None, None, Some(&food.slug), None),
            verdicts,
            meal_slots: snapshot
                .meal_slots
                .iter()
                .filter(|slot| slot.items.as_array().is_some_and(|items| items.iter().any(|item| item.as_str() == Some(food.slug.as_str()))))
                .map(|slot| MealSlotBriefDto {
                    country: slot.country_code.clone(),
                    slug: slot.slug.clone(),
                    name: index.text(&slot.name),
                    time: slot.time_hint.clone(),
                    image: media_url(slot.media_id),
                    cutout: media_url(slot.cutout_media_id),
                })
                .collect(),
            swaps: Self::swaps(snapshot, &index, food),
            pairs: pairs::for_food(&index, food.id),
            sources: Self::sources_for(&index, &condition_ids),
        })
    }

    fn swaps(snapshot: &CatalogSnapshot, index: &CatalogIndex<'_>, food: &crate::app::models::food::Model) -> Vec<FoodSwapDto> {
        let mut swaps: Vec<FoodSwapDto> = snapshot
            .foods
            .iter()
            .filter(|other| other.id != food.id && other.category_id == food.category_id)
            .filter_map(|other| {
                Self::better_for(snapshot, other).map(|recommended_for| FoodSwapDto {
                    slug: other.slug.clone(),
                    name: index.text(&other.name),
                    image: index.food_image(other),
                    cutout: index.food_cutout(other),
                    recommended_for,
                })
            })
            .collect();
        swaps.sort_by_key(|swap| std::cmp::Reverse(swap.recommended_for));
        swaps.truncate(4);
        swaps
    }

    /// How many conditions recommend a food that may stand in for another; none when one of them says avoid.
    fn better_for(snapshot: &CatalogSnapshot, food: &crate::app::models::food::Model) -> Option<usize> {
        let mut recommended_for = 0;
        for rule in snapshot.rules.iter().filter(|rule| rule.food_id == food.id) {
            match rule.verdict {
                Verdict::Avoid => return None,
                Verdict::Recommended => recommended_for += 1,
                _ => {}
            }
        }
        (food.active && recommended_for > 0).then_some(recommended_for)
    }

    /// Sources behind the given conditions, then the general ones; each source once, in link order.
    pub fn sources_for(index: &CatalogIndex<'_>, condition_ids: &[i32]) -> Vec<SourceDto> {
        let mut links: Vec<_> = index
            .snapshot
            .source_links
            .iter()
            .filter(|link| link.condition_id.is_none_or(|id| condition_ids.contains(&id)))
            .collect();
        links.sort_by_key(|link| (link.condition_id.is_none(), link.sort));
        let mut seen = Vec::new();
        links
            .into_iter()
            .filter(|link| {
                let fresh = !seen.contains(&link.source_id);
                seen.push(link.source_id);
                fresh
            })
            .filter_map(|link| index.snapshot.sources.iter().find(|source| source.id == link.source_id))
            .map(|source| SourceDto {
                title: index.text(&source.title),
                publisher: source.publisher.clone(),
                url: source.url.clone(),
                year: source.year,
            })
            .collect()
    }

    /// The live foods a search means: those with the words in their name (a name with a word that begins so comes first: "amra"
    /// is আমড়া before কামরাঙা), or the nearest names when the words are misspelled.
    fn named<'a>(snapshot: &'a CatalogSnapshot, needle: Option<&str>) -> Vec<&'a crate::app::models::food::Model> {
        let live = || snapshot.foods.iter().filter(|food| food.active);
        let Some(text) = needle else { return live().collect() };
        let mut found: Vec<_> = live().filter(|food| food.slug.contains(text) || matches(&food.name, text)).collect();
        if found.is_empty() {
            return spelling::nearest(live(), |food| &food.name, text);
        }
        found.sort_by_key(|food| !spelling::begins(&food.name, text));
        found
    }

    pub fn search_foods(
        snapshot: &CatalogSnapshot,
        query: Option<&str>,
        category: Option<&str>,
        season_now: bool,
        locale: Locale,
    ) -> Vec<FoodSearchDto> {
        let index = CatalogIndex::new(snapshot, locale);
        let month = current_month();
        let needle = query.map(|text| text.trim().to_lowercase()).filter(|text| !text.is_empty());
        // each food's usual form, looked up once (not a scan of every variant per food)
        let usual: std::collections::HashMap<i32, &crate::app::models::food_variant::Model> =
            snapshot.variants.iter().filter(|variant| variant.is_default).map(|variant| (variant.food_id, variant)).collect();
        // the foods that may stand in for another, looked up once: (category, food)
        let better: Vec<(i32, i32)> =
            snapshot.foods.iter().filter(|food| Self::better_for(snapshot, food).is_some()).map(|food| (food.category_id, food.id)).collect();
        Self::named(snapshot, needle.as_deref())
            .into_iter()
            .filter(|food| category.is_none_or(|slug| index.category_slug(food.category_id) == slug))
            .filter(|food| !season_now || season_of(food).contains(&month))
            .take(SEARCH_LIMIT)
            .map(|food| FoodSearchDto {
                slug: food.slug.clone(),
                name: index.text(&food.name),
                image: index.food_image(food),
                cutout: index.food_cutout(food),
                origin: food.origin,
                season: season_of(food),
                in_season: season_of(food).contains(&month),
                category: index.category_slug(food.category_id),
                subcategory: index.subcategory(food.subcategory_id).map(|sub| sub.slug),
                gi: food.gi,
                age_from_months: food.age_from_months,
                macros: usual.get(&food.id).and_then(|variant| preparation::macros(&index, variant)),
                has_swaps: better.iter().any(|(category, id)| *category == food.category_id && *id != food.id),
                verdicts: snapshot
                    .rules
                    .iter()
                    .filter(|rule| rule.food_id == food.id)
                    .filter_map(|rule| {
                        index.condition(rule.condition_id).map(|condition| FoodVerdictDto {
                            condition: condition.slug.clone(),
                            verdict: rule.verdict,
                            reason: index.text(&rule.reason),
                        })
                    })
                    .collect(),
            })
            .collect()
    }
}
