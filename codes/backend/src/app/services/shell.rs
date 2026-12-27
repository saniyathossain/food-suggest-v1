//! What the server knows about a page before the app runs: whether the address exists, its title and description in the reader's language,
//! the page's code (so the browser fetches it beside the app, not after it) and its largest picture. The page itself is drawn by the app
//! (frontend: App.tsx has the same addresses).
use crate::app::dtos::catalog::NutrientsDto;
use crate::app::enums::{Locale, Verdict};
use crate::app::models::food;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::home::{condition_pick, hero_preload, pick_preload, preload_link, BAND_CUTOUT_SIZES, BAND_PHOTO_SIZES};
use crate::app::services::seo::graph::{self, Site};
use crate::app::services::seo::words::{around, plain};
use crate::app::services::{preparation, CatalogIndex};
use crate::app::support::i18n::digits;
use serde_json::Value;

const BRAND: &str = "Pathya";

/// Who asks, and when: the home page opens with another picture for a member, by the minute of the day.
#[derive(Clone, Copy)]
pub struct Reader {
    pub locale: Locale,
    pub is_member: bool,
    pub minute: u16,
}

/// The page in plain words, for whoever runs no JavaScript (services/seo).
#[derive(Debug, Default, PartialEq, Eq)]
pub struct Words {
    pub heading: String,
    pub lines: Vec<String>,
    /// name and path
    pub links: Vec<(String, String)>,
}

#[derive(Debug, Default, PartialEq)]
pub struct Shell {
    pub title: Option<String>,
    pub description: Option<String>,
    /// `<link rel="preload">` for the largest picture
    pub picture: Option<String>,
    /// the source file of the page's own code; empty when the app's first file draws it
    pub module: &'static str,
    /// the one address search engines keep it under; None = they keep it not at all
    pub path: Option<String>,
    /// the picture that goes with a shared link
    pub image: Option<String>,
    pub is_article: bool,
    /// schema.org
    pub graph: Vec<Value>,
    pub words: Words,
}

/// A word for the head: the text, cut nowhere, safe inside an attribute and an element.
pub fn escaped(text: &str) -> String {
    text.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;").replace('"', "&quot;")
}

fn branded(title: &str) -> String {
    format!("{title} · {BRAND}")
}

fn photo(media_id: Option<i32>) -> Option<String> {
    media_id.map(|id| preload_link(&format!("/media/{id}"), BAND_PHOTO_SIZES))
}

fn shared(media_id: Option<i32>) -> Option<String> {
    media_id.map(|id| format!("/media/{id}?w=1200"))
}

/// About as much as a results page shows, cut between two words.
const MOST_DESCRIPTION: usize = 158;

fn shortened(text: &str) -> String {
    if text.chars().count() <= MOST_DESCRIPTION {
        return text.to_owned();
    }
    let kept: String = text.chars().take(MOST_DESCRIPTION).collect();
    format!("{}…", kept.rsplit_once(' ').map_or(kept.as_str(), |(whole, _)| whole).trim_end_matches([',', ';', ':', '।', '.']))
}

/// The page about one thing.
struct Subject<'a> {
    index: &'a CatalogIndex<'a>,
    site: Site<'a>,
    section: &'static str,
    slug: &'a str,
}

impl Subject<'_> {
    fn path(&self) -> String {
        format!("/{}/{}", self.section, self.slug)
    }

    /// Home > the list it stands in > itself.
    fn trail(&self, name: &str) -> Value {
        let list = match self.section {
            "food" => "/foods",
            "recipe" => "/recipes",
            "read" => "/read",
            "medicines" => "/medicines",
            _ => "/plan",
        };
        let list_name = plain(list).map_or("", |page| page.said(self.site.locale).title);
        graph::crumbs(self.site, &[(BRAND, "/"), (list_name, list), (name, &self.path())])
    }

    fn shell(&self, title: String, name: &str, description: &str) -> Shell {
        let words = Words { heading: name.to_owned(), lines: vec![description.to_owned()], links: Vec::new() };
        let description = Some(shortened(description)).filter(|text| !text.is_empty());
        Shell { title: Some(branded(&title)), description, path: Some(self.path()), graph: vec![self.trail(name)], words, ..Shell::default() }
    }

    /// Foods with one of these verdicts for a condition, as links.
    fn foods_with(&self, condition_id: i32, verdict: Verdict, most: usize) -> Vec<&food::Model> {
        let rules = self.index.snapshot.rules.iter().filter(|rule| rule.condition_id == condition_id && rule.verdict == verdict);
        rules.filter_map(|rule| self.index.food(rule.food_id)).take(most).collect()
    }

    fn condition(&self) -> Option<Shell> {
        let (index, words) = (self.index, around(self.site.locale));
        let model = index.condition_by_slug(self.slug)?;
        let name = index.text(&model.name);
        let mut shell = self.shell((words.condition)(&name), &name, &index.text(&model.summary));
        shell.picture = condition_pick(index, model).map(|pick| preload_link(&pick.cutout, BAND_CUTOUT_SIZES)).or_else(|| photo(model.media_id));
        shell.module = "src/pages/Condition.tsx";
        shell.image = shared(model.media_id);
        shell.graph.push(graph::condition(self.site, index, model, &self.path()));
        for (verdict, said) in [(Verdict::Recommended, ["Eat more", "বেশি খান"]), (Verdict::Limit, ["Go easy on", "কম খান"]), (Verdict::Avoid, ["Better left", "বাদ দিন"])] {
            let foods = self.foods_with(model.id, verdict, 15);
            if !foods.is_empty() {
                let names = foods.iter().map(|food| index.text(&food.name)).collect::<Vec<_>>().join(", ");
                shell.words.lines.push(format!("{}: {names}.", said[usize::from(self.site.locale == Locale::Bn)]));
            }
            shell.words.links.extend(foods.iter().map(|food| (index.text(&food.name), format!("/food/{}", food.slug))));
        }
        Some(shell)
    }

    /// "100 g has 68 kcal; 5 conditions have advice on it."
    fn food_line(&self, model: &food::Model) -> String {
        let locale = self.site.locale;
        let form = self.index.snapshot.variants.iter().filter(|item| item.food_id == model.id).max_by_key(|item| item.is_default);
        let kcal = form.and_then(|item| serde_json::from_value::<NutrientsDto>(item.per_100g.clone()).ok()?.kcal.map(|kcal| (digits(&format!("{kcal:.0}"), locale), self.index.text(&item.name))));
        let advised = |wanted: &[Verdict]| {
            let rules = self.index.snapshot.rules.iter().filter(|rule| rule.food_id == model.id && wanted.contains(&rule.verdict));
            rules.filter_map(|rule| self.index.condition(rule.condition_id).filter(|item| item.active)).map(|item| self.index.text(&item.name)).collect::<Vec<_>>().join(", ")
        };
        let (good, less) = (advised(&[Verdict::Recommended]), advised(&[Verdict::Limit, Verdict::Avoid]));
        let parts = match locale {
            Locale::Bn => [kcal.map(|(kcal, form)| format!("১০০ গ্রামে {kcal} ক্যালরি ({form})।")), (!good.is_empty()).then(|| format!("ভালো: {good}।")), (!less.is_empty()).then(|| format!("কম বা বাদ: {less}।"))],
            Locale::En => [kcal.map(|(kcal, form)| format!("{kcal} kcal in 100 g ({form}).")), (!good.is_empty()).then(|| format!("Good with: {good}.")), (!less.is_empty()).then(|| format!("Less or none with: {less}."))],
        };
        parts.into_iter().flatten().collect::<Vec<_>>().join(" ")
    }

    /// A food's page opens with its cut-out, else its first photo (components/food/FoodHero.tsx).
    fn food(&self) -> Option<Shell> {
        let (index, words) = (self.index, around(self.site.locale));
        let model = index.food_by_slug(self.slug)?;
        let name = index.text(&model.name);
        let photos = preparation::photos_of(index, model);
        let first = photos.iter().find(|item| item.transparent).or_else(|| photos.first());
        let mut shell = self.shell((words.food)(&name), &name, &self.food_line(model));
        shell.picture = first.map(|item| preload_link(&item.url, if item.transparent { BAND_CUTOUT_SIZES } else { BAND_PHOTO_SIZES }));
        shell.module = "src/pages/Food.tsx";
        shell.image = shared(model.media_id);
        Some(shell)
    }

    fn recipe(&self) -> Option<Shell> {
        let (index, words) = (self.index, around(self.site.locale));
        let model = index.snapshot.recipes.iter().find(|item| item.published && item.slug == self.slug)?;
        let name = index.text(&model.title);
        let mut shell = self.shell((words.recipe)(&name), &name, &index.text(&model.summary));
        shell.picture = photo(model.media_id);
        shell.module = "src/pages/Recipe.tsx";
        shell.image = shared(model.media_id);
        shell.graph.push(graph::recipe(self.site, index, model, &self.path()));
        shell.words.lines.push(graph::ingredient_lines(index, model).join("; "));
        shell.words.lines.extend(texts(index, &model.steps));
        Some(shell)
    }

    fn article(&self) -> Option<Shell> {
        let index = self.index;
        let model = index.snapshot.posts.iter().find(|item| item.published && item.slug == self.slug)?;
        let name = index.text(&model.title);
        let mut shell = self.shell(name.clone(), &name, &index.text(&model.excerpt));
        shell.picture = photo(model.media_id);
        shell.module = "src/pages/Article.tsx";
        shell.image = shared(model.media_id);
        shell.is_article = true;
        shell.graph.push(graph::article(self.site, index, model, &self.path()));
        shell.words.lines.extend(texts(index, &model.body).iter().map(|line| line.trim_start_matches(['#', '-', ' ']).to_owned()));
        Some(shell)
    }

    fn medicine(&self) -> Option<Shell> {
        let (index, words) = (self.index, around(self.site.locale));
        let model = index.snapshot.generics.iter().find(|item| item.active && item.slug == self.slug)?;
        let line = format!("{} ({}). {}", model.name, index.text(&model.group_name), index.text(&model.how_to_take));
        let mut shell = self.shell((words.medicine)(&model.name), &model.name, &line);
        shell.module = "src/pages/Medicine.tsx";
        shell.graph.push(graph::medicine(self.site, index, model, &self.path()));
        Some(shell)
    }
}

/// A list of lines, or an object holding one list for each language.
fn texts(index: &CatalogIndex<'_>, value: &Value) -> Vec<String> {
    value.as_array().into_iter().flatten().map(|item| index.text(item)).filter(|text| !text.is_empty()).collect()
}

/// Where to go on from a page without a subject: the other open pages, and on the front page and the plan the conditions.
fn onward(index: &CatalogIndex<'_>, path: &str, locale: Locale) -> Vec<(String, String)> {
    let pages = crate::app::services::seo::words::PAGES.iter().filter(|page| page.is_public && page.path != path).map(|page| (page.said(locale).title.to_owned(), page.path.to_owned()));
    let named = |section: &str, name: &Value, slug: &str| (index.text(name), format!("/{section}/{slug}"));
    let snapshot = index.snapshot;
    let own: Vec<(String, String)> = match path {
        "/" | "/plan" => snapshot.conditions.iter().filter(|item| item.active).map(|item| named("condition", &item.name, &item.slug)).collect(),
        "/recipes" => snapshot.recipes.iter().filter(|item| item.published).map(|item| named("recipe", &item.title, &item.slug)).collect(),
        "/read" => snapshot.posts.iter().filter(|item| item.published).map(|item| named("read", &item.title, &item.slug)).collect(),
        "/medicines" => snapshot.generics.iter().filter(|item| item.active).map(|item| (item.name.clone(), format!("/medicines/{}", item.slug))).collect(),
        _ => Vec::new(),
    };
    own.into_iter().chain(pages).collect()
}

fn plain_page(index: &CatalogIndex<'_>, path: &str, reader: Reader, site: Site<'_>) -> Option<Shell> {
    let page = plain(path)?;
    let said = page.said(reader.locale);
    let picture = match (path, reader.is_member) {
        ("/", true) => hero_preload(index.snapshot, reader.minute),
        ("/", false) => pick_preload(index.snapshot),
        _ => None,
    };
    let title = Some(if path == "/" { said.title.to_owned() } else { branded(said.title) });
    if !page.is_public {
        return Some(Shell { title, picture, module: page.module, ..Shell::default() });
    }
    let graph = if path == "/" { graph::site(site, said.description) } else { vec![graph::crumbs(site, &[(BRAND, "/"), (said.title, path)])] };
    let words = Words { heading: said.title.to_owned(), lines: vec![said.description.to_owned()], links: onward(index, path, reader.locale) };
    Some(Shell { title, description: Some(said.description.to_owned()), picture, module: page.module, path: Some(path.to_owned()), graph, words, ..Shell::default() })
}

/// The page at `path`, or None when there is no such page. `base` is the site's public address.
pub fn page_at(snapshot: &CatalogSnapshot, path: &str, reader: Reader, base: &str) -> Option<Shell> {
    let path = if path.len() > 1 { path.trim_end_matches('/') } else { path };
    if path == "/admin" || path.starts_with("/admin/") {
        return Some(Shell { module: "src/pages/Admin.tsx", ..Shell::default() });
    }
    let index = CatalogIndex::new(snapshot, reader.locale);
    let site = Site { base, locale: reader.locale };
    if let Some(shell) = plain_page(&index, path, reader, site) {
        return Some(shell);
    }
    let (section, slug) = path.trim_start_matches('/').split_once('/')?;
    let about = |section, slug| Subject { index: &index, site, section, slug };
    match section {
        "condition" => about("condition", slug).condition(),
        "food" => about("food", slug).food(),
        // cook mode is the recipe itself, step by step: search engines keep the recipe
        "recipe" => match slug.strip_suffix("/cook") {
            Some(dish) => Some(Shell { picture: None, path: None, graph: Vec::new(), module: "src/pages/Cook.tsx", ..about("recipe", dish).recipe()? }),
            None => about("recipe", slug).recipe(),
        },
        "read" => about("read", slug).article(),
        "medicines" => about("medicines", slug).medicine(),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::{escaped, page_at, shortened, Reader};
    use crate::app::enums::Locale;
    use crate::app::repositories::CatalogSnapshot;
    use serde_json::json;

    const BASE: &str = "https://pathya.example";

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
        page_at(&data(), path, Reader { locale: Locale::En, is_member: false, minute: 0 }, BASE)
    }

    #[test]
    fn unknown_addresses_are_told_apart_from_known_ones() {
        for path in ["/", "/foods", "/foods/", "/tools/bmi", "/admin", "/admin/foods", "/condition/gout", "/food/rice"] {
            assert!(at(path).is_some(), "{path} is a page");
        }
        for path in ["/nope", "/tools", "/condition", "/condition/nope", "/food/nope", "/food/rice/more", "/recipe/x", "/recipe/x/cook", "/read/x", "/administrator"] {
            assert!(at(path).is_none(), "{path} is no page");
        }
    }

    #[test]
    fn a_condition_opens_with_a_fresh_food_it_is_advised() {
        let shell = at("/condition/gout").expect("a page");
        assert_eq!(shell.title.as_deref(), Some("Gout \"A\": what to eat and what to avoid · Pathya"));
        assert_eq!(shell.description.as_deref(), Some("Less salt"));
        assert!(shell.picture.expect("a picture").contains("/media/12?w=480 480w"), "guava, not water");
    }

    #[test]
    fn a_food_opens_with_its_cut_out_else_its_photo_and_speaks_the_language() {
        assert!(at("/food/guava").and_then(|shell| shell.picture).expect("a picture").contains("/media/12?"));
        assert!(at("/food/rice").and_then(|shell| shell.picture).expect("a picture").contains("/media/43?"));
        let bangla = page_at(&data(), "/food/rice", Reader { locale: Locale::Bn, is_member: false, minute: 0 }, BASE).expect("a page");
        assert_eq!(bangla.title.as_deref(), Some("ভাত: ক্যালরি, পুষ্টি আর কোন রোগে মানায় · Pathya"));
    }

    #[test]
    fn the_front_page_introduces_itself_in_bangla_when_asked() {
        let front = |locale| page_at(&data(), "/", Reader { locale, is_member: false, minute: 0 }, BASE).expect("a page");
        assert!(front(Locale::Bn).title.is_some_and(|title| title.starts_with("পথ্য")));
        assert!(front(Locale::En).title.is_some_and(|title| title.starts_with("Pathya")));
    }

    #[test]
    fn only_open_pages_have_an_address_for_search_engines() {
        for (path, kept) in [("/", Some("/")), ("/foods/", Some("/foods")), ("/food/rice", Some("/food/rice")), ("/account", None), ("/login", None), ("/admin/foods", None)] {
            assert_eq!(at(path).expect("a page").path.as_deref(), kept, "{path}");
        }
    }

    #[test]
    fn a_condition_can_be_read_without_running_anything() {
        let shell = at("/condition/gout").expect("a page");
        assert!(shell.words.lines.iter().any(|line| line == "Better left: rice."));
        assert!(shell.words.links.contains(&("guava".to_owned(), "/food/guava".to_owned())));
        assert_eq!(shell.graph[1]["about"]["@type"], "MedicalCondition");
        assert!(shell.graph[1].get("lastReviewed").is_none(), "nobody marked it");
    }

    #[test]
    fn a_long_text_is_cut_between_two_words() {
        let short = shortened(&"words and ".repeat(40));
        assert!(short.chars().count() <= 160 && short.ends_with('…') && !short.contains(" …"), "{short}");
        assert_eq!(shortened("short"), "short");
    }

    #[test]
    fn text_for_the_head_cannot_leave_it() {
        assert_eq!(escaped(r#"</title><script>"&"#), "&lt;/title&gt;&lt;script&gt;&quot;&amp;");
    }
}
