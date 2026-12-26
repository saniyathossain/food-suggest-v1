//! What the server knows about a page before the app runs: whether the address exists, its title and description in the reader's language,
//! the page's code (so the browser fetches it beside the app, not after it) and its largest picture. The page itself is drawn by the app
//! (frontend: App.tsx has the same addresses).
use crate::app::enums::Locale;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::home::{condition_pick, hero_preload, pick_preload, preload_link, BAND_CUTOUT_SIZES, BAND_PHOTO_SIZES};
use crate::app::services::{preparation, CatalogIndex};

const BRAND: &str = "Pathya";
/// The front page in Bangla; the built index.html has the same in English (frontend: `missing.front` in src/lang).
const FRONT_BN: (&str, &str) = (
    "পথ্য: কোন রোগে কী খাবেন",
    "ডায়াবেটিস, রক্তচাপ, হাঁপানি ও অন্যান্য রোগে কী খাবেন, কখন খাবেন আর কী কমাবেন। বাংলাদেশের খাবার, বাংলা ও ইংরেজিতে।",
);

/// Addresses without a name in them, and the module that draws each.
const PLAIN: [(&str, &str); 16] = [
    ("/", ""),
    ("/plan", "src/pages/Plan.tsx"),
    ("/planner", "src/pages/Planner.tsx"),
    ("/fasting", "src/pages/Fasting.tsx"),
    ("/foods", "src/pages/Foods.tsx"),
    ("/recipes", "src/pages/Recipes.tsx"),
    ("/read", "src/pages/Read.tsx"),
    ("/medicines", "src/pages/Medicines.tsx"),
    ("/tools/bmi", "src/pages/Bmi.tsx"),
    ("/pricing", "src/pages/Pricing.tsx"),
    ("/login", "src/pages/Auth.tsx"),
    ("/register", "src/pages/Auth.tsx"),
    ("/forgot", "src/pages/Auth.tsx"),
    ("/reset", "src/pages/Auth.tsx"),
    ("/account", "src/pages/Account.tsx"),
    ("/welcome", "src/pages/Account.tsx"),
];

/// Who asks, and when: the home page opens with another picture for a member, by the minute of the day.
#[derive(Clone, Copy)]
pub struct Reader {
    pub locale: Locale,
    pub is_member: bool,
    pub minute: u16,
}

#[derive(Debug, Default, PartialEq, Eq)]
pub struct Shell {
    pub title: Option<String>,
    pub description: Option<String>,
    /// `<link rel="preload">` for the largest picture
    pub picture: Option<String>,
    /// the source file of the page's own code; empty when the app's first file draws it
    pub module: &'static str,
}

/// A word for the head: the text, cut nowhere, safe inside an attribute and an element.
pub fn escaped(text: &str) -> String {
    text.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;").replace('"', "&quot;")
}

fn named(title: &str, description: Option<String>, picture: Option<String>, module: &'static str) -> Shell {
    Shell { title: Some(format!("{title} · {BRAND}")), description: description.filter(|text| !text.is_empty()), picture, module }
}

fn photo(media_id: Option<i32>) -> Option<String> {
    media_id.map(|id| preload_link(&format!("/media/{id}"), BAND_PHOTO_SIZES))
}

fn condition(index: &CatalogIndex<'_>, slug: &str) -> Option<Shell> {
    let model = index.condition_by_slug(slug)?;
    let picture = condition_pick(index, model).map(|pick| preload_link(&pick.cutout, BAND_CUTOUT_SIZES)).or_else(|| photo(model.media_id));
    Some(named(&index.text(&model.name), Some(index.text(&model.summary)), picture, "src/pages/Condition.tsx"))
}

/// A food's page opens with its cut-out, else its first photo (components/food/FoodHero.tsx).
fn food(index: &CatalogIndex<'_>, slug: &str) -> Option<Shell> {
    let model = index.food_by_slug(slug)?;
    let photos = preparation::photos_of(index, model);
    let first = photos.iter().find(|item| item.transparent).or_else(|| photos.first());
    let picture = first.map(|item| preload_link(&item.url, if item.transparent { BAND_CUTOUT_SIZES } else { BAND_PHOTO_SIZES }));
    Some(named(&index.text(&model.name), None, picture, "src/pages/Food.tsx"))
}

fn recipe(index: &CatalogIndex<'_>, slug: &str) -> Option<Shell> {
    let model = index.snapshot.recipes.iter().find(|item| item.published && item.slug == slug)?;
    Some(named(&index.text(&model.title), Some(index.text(&model.summary)), photo(model.media_id), "src/pages/Recipe.tsx"))
}

fn article(index: &CatalogIndex<'_>, slug: &str) -> Option<Shell> {
    let model = index.snapshot.posts.iter().find(|item| item.published && item.slug == slug)?;
    Some(named(&index.text(&model.title), Some(index.text(&model.excerpt)), photo(model.media_id), "src/pages/Article.tsx"))
}

fn medicine(index: &CatalogIndex<'_>, slug: &str) -> Option<Shell> {
    let model = index.snapshot.generics.iter().find(|item| item.active && item.slug == slug)?;
    Some(named(&model.name, None, None, "src/pages/Medicine.tsx"))
}

/// The page at `path`, or None when there is no such page.
pub fn page_at(snapshot: &CatalogSnapshot, path: &str, reader: Reader) -> Option<Shell> {
    let path = if path.len() > 1 { path.trim_end_matches('/') } else { path };
    if path == "/admin" || path.starts_with("/admin/") {
        return Some(Shell { module: "src/pages/Admin.tsx", ..Shell::default() });
    }
    if let Some((_, module)) = PLAIN.iter().find(|(known, _)| *known == path) {
        let picture = match (path, reader.is_member) {
            ("/", true) => hero_preload(snapshot, reader.minute),
            ("/", false) => pick_preload(snapshot),
            _ => None,
        };
        let bangla = (path == "/" && reader.locale == Locale::Bn).then_some(FRONT_BN);
        return Some(Shell { module, picture, title: bangla.map(|(title, _)| title.to_owned()), description: bangla.map(|(_, text)| text.to_owned()) });
    }
    let index = CatalogIndex::new(snapshot, reader.locale);
    let (section, slug) = path.trim_start_matches('/').split_once('/')?;
    match section {
        "condition" => condition(&index, slug),
        "food" => food(&index, slug),
        "recipe" => recipe(&index, slug),
        "read" => article(&index, slug),
        "medicines" => medicine(&index, slug),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::{escaped, page_at, Reader};
    use crate::app::enums::Locale;
    use crate::app::repositories::CatalogSnapshot;
    use serde_json::json;

    fn data() -> CatalogSnapshot {
        let food = |id: i32, slug: &str, category: i32, cutout: Option<i32>| json!({ "id": id, "slug": slug, "category_id": category, "name": { "en": slug, "bn": "ভাত" }, "country_code": null, "active": true,
            "media_id": 40 + id, "cutout_media_id": cutout, "gi": null, "gi_source_id": null, "subcategory_id": null, "origin": "local", "season": [] });
        let category = |id: i32, slug: &str| json!({ "id": id, "slug": slug, "name": {}, "icon": "x", "color": "#000", "sort": 0, "media_id": null });
        let rule = |id: i32, food_id: i32, verdict: &str| json!({ "id": id, "condition_id": 1, "food_id": food_id, "verdict": verdict, "reason": {} });
        serde_json::from_value(json!({
            "countries": [], "timing": [], "habits": [], "meal_slots": [], "notes": [],
            "conditions": [{ "id": 1, "slug": "gout", "name": { "en": "Gout \"A\"" }, "summary": { "en": "Less salt" }, "icon": "x", "color": "#000", "sort": 0, "active": true, "media_id": 9 }],
            "categories": [category(1, "drinks"), category(2, "fruits")],
            "foods": [food(1, "water", 1, Some(11)), food(2, "guava", 2, Some(12)), food(3, "rice", 1, None)],
            "rules": [rule(1, 1, "recommended"), rule(2, 2, "recommended"), rule(3, 3, "avoid")]
        }))
        .expect("snapshot")
    }

    fn at(path: &str) -> Option<super::Shell> {
        page_at(&data(), path, Reader { locale: Locale::En, is_member: false, minute: 0 })
    }

    #[test]
    fn unknown_addresses_are_told_apart_from_known_ones() {
        for path in ["/", "/foods", "/foods/", "/tools/bmi", "/admin", "/admin/foods", "/condition/gout", "/food/rice"] {
            assert!(at(path).is_some(), "{path} is a page");
        }
        for path in ["/nope", "/tools", "/condition", "/condition/nope", "/food/nope", "/food/rice/more", "/recipe/x", "/read/x", "/administrator"] {
            assert!(at(path).is_none(), "{path} is no page");
        }
    }

    #[test]
    fn a_condition_opens_with_a_fresh_food_it_is_advised() {
        let shell = at("/condition/gout").expect("a page");
        assert_eq!(shell.title.as_deref(), Some("Gout \"A\" · Pathya"));
        assert_eq!(shell.description.as_deref(), Some("Less salt"));
        assert!(shell.picture.expect("a picture").contains("/media/12?w=480 480w"), "guava, not water");
    }

    #[test]
    fn a_food_opens_with_its_cut_out_else_its_photo_and_speaks_the_language() {
        assert!(at("/food/guava").and_then(|shell| shell.picture).expect("a picture").contains("/media/12?"));
        assert!(at("/food/rice").and_then(|shell| shell.picture).expect("a picture").contains("/media/43?"));
        let bangla = page_at(&data(), "/food/rice", Reader { locale: Locale::Bn, is_member: false, minute: 0 }).expect("a page");
        assert_eq!(bangla.title.as_deref(), Some("ভাত · Pathya"));
    }

    #[test]
    fn the_front_page_introduces_itself_in_bangla_when_asked() {
        let front = |locale| page_at(&data(), "/", Reader { locale, is_member: false, minute: 0 }).expect("a page");
        assert!(front(Locale::Bn).title.is_some_and(|title| title.starts_with("পথ্য")));
        assert!(front(Locale::En).title.is_none(), "the built page has it");
    }

    #[test]
    fn text_for_the_head_cannot_leave_it() {
        assert_eq!(escaped(r#"</title><script>"&"#), "&lt;/title&gt;&lt;script&gt;&quot;&amp;");
    }
}
