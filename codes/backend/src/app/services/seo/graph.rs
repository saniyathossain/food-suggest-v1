//! What a page is about, for machines (schema.org, JSON-LD). It says what the page says and no more: no rating, no doctor, no review that is
//! not there.
use crate::app::enums::Locale;
use crate::app::models::{condition, medicine_generic, post, recipe};
use crate::app::services::CatalogIndex;
use serde_json::{json, Value};

const BRAND: &str = "Pathya";

/// Where the site lives and in which language it speaks.
#[derive(Clone, Copy)]
pub struct Site<'a> {
    pub base: &'a str,
    pub locale: Locale,
}

impl Site<'_> {
    /// The address of a page in this language: English is the plain one.
    pub fn address(self, path: &str) -> String {
        address(self.base, path, self.locale)
    }

    fn language(self) -> &'static str {
        if self.locale == Locale::Bn { "bn-BD" } else { "en" }
    }

    fn maker(self) -> Value {
        json!({ "@type": "Organization", "@id": format!("{}/#maker", self.base), "name": BRAND, "url": format!("{}/", self.base), "logo": format!("{}/icons/icon-512.png", self.base) })
    }
}

pub fn address(base: &str, path: &str, locale: Locale) -> String {
    format!("{base}{path}{}", if locale == Locale::Bn { "?lang=bn" } else { "" })
}

/// Home > list > this page.
pub fn crumbs(site: Site<'_>, trail: &[(&str, &str)]) -> Value {
    let items: Vec<Value> = trail.iter().enumerate().map(|(at, (name, path))| json!({ "@type": "ListItem", "position": at + 1, "name": name, "item": site.address(path) })).collect();
    json!({ "@type": "BreadcrumbList", "itemListElement": items })
}

pub fn site(site: Site<'_>, description: &str) -> Vec<Value> {
    vec![
        json!({ "@type": "WebSite", "@id": format!("{}/#site", site.base), "name": BRAND, "alternateName": "পথ্য", "url": format!("{}/", site.base), "description": description, "inLanguage": ["en", "bn-BD"], "publisher": { "@id": format!("{}/#maker", site.base) } }),
        site.maker(),
    ]
}

fn picture(site: Site<'_>, media_id: Option<i32>) -> Option<String> {
    media_id.map(|id| format!("{}/media/{id}?w=1200", site.base))
}

fn lines(index: &CatalogIndex<'_>, value: &Value) -> Vec<String> {
    value.as_array().into_iter().flatten().map(|item| index.text(item)).filter(|text| !text.is_empty()).collect()
}

fn without_nulls(mut value: Value) -> Value {
    if let Value::Object(fields) = &mut value {
        fields.retain(|_, inner| !inner.is_null());
    }
    value
}

pub fn ingredient_lines(index: &CatalogIndex<'_>, model: &recipe::Model) -> Vec<String> {
    let of = |row: &Value, key: &str| row.get(key).map(|value| index.text(value)).unwrap_or_default();
    model.ingredients.as_array().into_iter().flatten().map(|row| format!("{} {}", of(row, "amount"), of(row, "item")).trim().to_owned()).filter(|line| !line.is_empty()).collect()
}

pub fn recipe(site: Site<'_>, index: &CatalogIndex<'_>, model: &recipe::Model, path: &str) -> Value {
    let steps: Vec<Value> = lines(index, &model.steps).into_iter().enumerate().map(|(at, text)| json!({ "@type": "HowToStep", "position": at + 1, "text": text })).collect();
    without_nulls(json!({
        "@type": "Recipe",
        "name": index.text(&model.title),
        "description": index.text(&model.summary),
        "url": site.address(path),
        "image": picture(site, model.media_id),
        "inLanguage": site.language(),
        "recipeCuisine": "Bangladeshi",
        "prepTime": format!("PT{}M", model.prep_minutes),
        "cookTime": format!("PT{}M", model.cook_minutes),
        "totalTime": format!("PT{}M", model.prep_minutes + model.cook_minutes),
        "recipeYield": model.servings.to_string(),
        "recipeIngredient": ingredient_lines(index, model),
        "recipeInstructions": steps,
        "author": site.maker(),
    }))
}

pub fn article(site: Site<'_>, index: &CatalogIndex<'_>, model: &post::Model, path: &str) -> Value {
    without_nulls(json!({
        "@type": "Article",
        "headline": index.text(&model.title),
        "description": index.text(&model.excerpt),
        "url": site.address(path),
        "mainEntityOfPage": site.address(path),
        "image": picture(site, model.media_id),
        "datePublished": model.published_on,
        "inLanguage": site.language(),
        "author": site.maker(),
        "publisher": site.maker(),
    }))
}

pub fn condition(site: Site<'_>, index: &CatalogIndex<'_>, model: &condition::Model, path: &str) -> Value {
    without_nulls(json!({
        "@type": "MedicalWebPage",
        "name": index.text(&model.name),
        "description": index.text(&model.summary),
        "url": site.address(path),
        "image": picture(site, model.media_id),
        "inLanguage": site.language(),
        "about": { "@type": "MedicalCondition", "name": index.text(&model.name) },
        "audience": { "@type": "PeopleAudience", "geographicArea": { "@type": "Country", "name": "Bangladesh" } },
        // only a page that a reviewer really marked
        "lastReviewed": model.reviewed_on,
        "publisher": site.maker(),
    }))
}

pub fn medicine(site: Site<'_>, index: &CatalogIndex<'_>, model: &medicine_generic::Model, path: &str) -> Value {
    json!({
        "@type": "MedicalWebPage",
        "name": model.name,
        "description": index.text(&model.how_to_take),
        "url": site.address(path),
        "inLanguage": site.language(),
        "about": { "@type": "Drug", "nonProprietaryName": model.name, "name": model.name, "drugClass": index.text(&model.group_name) },
        "publisher": site.maker(),
    })
}

/// The whole block, safe inside a `<script>`: no `<` can end it.
pub fn block(graph: &[Value]) -> String {
    let text = json!({ "@context": "https://schema.org", "@graph": graph }).to_string();
    text.replace('<', "\\u003c").replace('>', "\\u003e").replace('&', "\\u0026").replace('\u{2028}', "\\u2028").replace('\u{2029}', "\\u2029")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn nothing_in_the_block_can_end_it() {
        let text = block(&[json!({ "name": "</script><script>alert(1)</script>&" })]);
        assert!(!text.contains('<') && !text.contains('&'));
        assert_eq!(serde_json::from_str::<Value>(&text).expect("json")["@graph"][0]["name"], "</script><script>alert(1)</script>&");
    }

    #[test]
    fn a_trail_counts_from_one_and_keeps_the_language() {
        let trail = crumbs(Site { base: "https://pathya.example", locale: Locale::Bn }, &[("পথ্য", "/"), ("খাবার", "/foods")]);
        assert_eq!(trail["itemListElement"][1]["position"], 2);
        assert_eq!(trail["itemListElement"][1]["item"], "https://pathya.example/foods?lang=bn");
    }
}
