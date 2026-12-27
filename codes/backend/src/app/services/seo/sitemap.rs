//! The sitemap: every open page in both languages, each naming the other, with the day it last changed and its picture.
use super::graph::address;
use super::words::PAGES;
use crate::app::enums::Locale;
use crate::app::repositories::CatalogSnapshot;
use crate::app::services::shell::escaped;
use std::collections::HashMap;

struct Entry {
    path: String,
    media_id: Option<i32>,
}

fn entries(snapshot: &CatalogSnapshot) -> Vec<Entry> {
    let of = |section: &str, slug: &str, media_id: Option<i32>| Entry { path: format!("/{section}/{slug}"), media_id };
    let plain = PAGES.iter().filter(|page| page.is_public).map(|page| Entry { path: page.path.to_owned(), media_id: None });
    let conditions = snapshot.conditions.iter().filter(|item| item.active).map(|item| of("condition", &item.slug, item.media_id));
    let foods = snapshot.foods.iter().filter(|item| item.active).map(|item| of("food", &item.slug, item.media_id));
    let recipes = snapshot.recipes.iter().filter(|item| item.published).map(|item| of("recipe", &item.slug, item.media_id));
    let medicines = snapshot.generics.iter().filter(|item| item.active).map(|item| of("medicines", &item.slug, None));
    let posts = snapshot.posts.iter().filter(|item| item.published).map(|item| of("read", &item.slug, item.media_id));
    plain.chain(conditions).chain(foods).chain(recipes).chain(medicines).chain(posts).collect()
}

/// `changed` = path to the day it last changed (YYYY-MM-DD).
pub fn xml(snapshot: &CatalogSnapshot, base: &str, changed: &HashMap<String, String>) -> String {
    let mut text = String::from("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\" xmlns:xhtml=\"http://www.w3.org/1999/xhtml\" xmlns:image=\"http://www.google.com/schemas/sitemap-image/1.1\">\n");
    for entry in entries(snapshot) {
        let [en, bn] = [Locale::En, Locale::Bn].map(|locale| escaped(&address(base, &entry.path, locale)));
        let day = changed.get(&entry.path).map(|day| format!("<lastmod>{day}</lastmod>")).unwrap_or_default();
        let others: String = [("en", &en), ("bn", &bn), ("x-default", &en)].iter().map(|(language, href)| format!("<xhtml:link rel=\"alternate\" hreflang=\"{language}\" href=\"{href}\"/>")).collect();
        let picture = entry.media_id.map(|id| format!("<image:image><image:loc>{base}/media/{id}?w=1200</image:loc></image:image>")).unwrap_or_default();
        for own in [&en, &bn] {
            text.push_str(&format!("<url><loc>{own}</loc>{day}{others}{picture}</url>\n"));
        }
    }
    text.push_str("</urlset>\n");
    text
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn both_languages_have_an_address_and_private_pages_have_none() {
        let changed = HashMap::from([("/foods".to_owned(), "2026-12-01".to_owned())]);
        let text = xml(&CatalogSnapshot::default(), "https://pathya.example", &changed);
        assert!(text.contains("<loc>https://pathya.example/foods</loc><lastmod>2026-12-01</lastmod>") && text.contains("<loc>https://pathya.example/foods?lang=bn</loc>"));
        for own in ["/login", "/account", "/admin", "/planner", "/cook"] {
            assert!(!text.contains(own), "{own}");
        }
    }
}
