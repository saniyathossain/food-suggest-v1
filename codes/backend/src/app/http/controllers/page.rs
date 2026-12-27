//! The app's shell for every address: the built index.html with what the server already knows about the page (services/shell.rs) written
//! into its head: the title and description, the page's code and its largest picture. An address that is no page answers 404, and the app
//! draws its not-found page there. What search engines and shared links are told is services/seo.
use crate::app::dtos::LocaleQuery;
use crate::app::enums::Locale;
use crate::app::http::middleware::session::cookie_token;
use crate::app::services::seo::{self, Told};
use crate::app::services::shell::{escaped, page_at, Reader, Shell};
use crate::app::support::bundle::Bundle;
use crate::app::support::clock::current_minute;
use crate::bootstrap::AppState;
use axum::extract::{Query, State};
use axum::http::header::{CACHE_CONTROL, CONTENT_TYPE};
use axum::http::request::Parts;
use axum::http::{HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use std::path::Path;

const TITLE: (&str, &str) = ("<title>", "</title>");
const DESCRIPTION: (&str, &str) = ("<meta name=\"description\" content=\"", "\"");
const NO_SCRIPT: &str = "<noscript>";
const ROBOTS_HEADER: &str = "x-robots-tag";

/// `html` with what stands between two marks replaced; unchanged when a mark is missing.
fn put_between(html: &str, (open, close): (&str, &str), text: &str) -> String {
    let Some(start) = html.find(open).map(|at| at + open.len()) else { return html.to_owned() };
    let Some(end) = html[start..].find(close).map(|at| at + start) else { return html.to_owned() };
    format!("{}{}{}", &html[..start], escaped(text), &html[end..])
}

/// The file with each language's words, named on `<html>`: the page's first script (public/theme.js) knows which one this device reads and asks
/// for it beside the app's first file.
fn words_of(bundle: &Bundle) -> String {
    [("en", "src/lang/en.ts"), ("bn", "src/lang/bn.ts")]
        .into_iter()
        .filter_map(|(lang, module)| bundle.file_of(module).map(|file| format!(r#" data-words-{lang}="/{file}""#)))
        .collect()
}

/// For which page and language the title was written: the app leaves it standing there, and names the tab itself everywhere else
/// (frontend: lib/title.ts). A page kept for offline use may be opened under another address.
fn said_of(shell: &Shell, path: &str, locale: Locale) -> String {
    let lang = if locale == Locale::Bn { "bn" } else { "en" };
    shell.title.as_ref().map(|_| format!(r#" data-said="{lang} {}""#, escaped(path))).unwrap_or_default()
}

/// `marks` go on `<html>`; `told` are the lines of services/seo.
fn dressed(html: &str, shell: &Shell, files: &[&str], marks: &str, told: &[String], locale: Locale) -> String {
    let mut page = html.replacen("<html lang=\"en\"", &format!("<html lang=\"en\"{marks}"), 1);
    if let Some(title) = &shell.title {
        page = put_between(&page, TITLE, title);
    }
    if let Some(description) = &shell.description {
        page = put_between(&page, DESCRIPTION, description);
    }
    let code = files.iter().map(|file| format!(r#"<link rel="modulepreload" crossorigin href="/{file}" />"#));
    let head: String = told.iter().cloned().chain(shell.picture.iter().cloned()).chain(code).map(|line| format!("  {line}\n  ")).collect();
    page = page.replacen("</head>", &format!("{head}</head>"), 1);
    if !shell.words.heading.is_empty() {
        page = page.replacen(NO_SCRIPT, &format!("{NO_SCRIPT}{}", seo::plain_words(shell, locale)), 1);
    }
    if locale == Locale::Bn {
        page = page.replacen("<html lang=\"en\"", "<html lang=\"bn\"", 1);
    }
    page
}

pub async fn show(State(state): State<AppState>, Query(query): Query<LocaleQuery>, parts: Parts) -> Response {
    let path = Path::new(&state.config.app.web_root).join("index.html");
    let Ok(html) = tokio::fs::read_to_string(&path).await else {
        return StatusCode::NOT_FOUND.into_response();
    };
    let locale = query.locale(Locale::En);
    let reader = Reader { locale, is_member: cookie_token(&parts).is_some(), minute: current_minute() };
    // a catalog hiccup only loses what the head would say, never the page
    let (status, shell) = match state.catalog.snapshot().await {
        Err(_) => (StatusCode::OK, Shell::default()),
        Ok(snapshot) => page_at(&snapshot, parts.uri.path(), reader, &state.config.app.url).map_or((StatusCode::NOT_FOUND, Shell::default()), |shell| (StatusCode::OK, shell)),
    };
    let config = &state.config;
    let told = if status == StatusCode::OK { seo::head_of(&shell, &Told { base: &config.app.url, locale, settings: &config.seo }) } else { Vec::new() };
    let marks = format!("{}{}", words_of(&state.bundle), said_of(&shell, parts.uri.path(), locale));
    let body = dressed(&html, &shell, &state.bundle.files_of(shell.module), &marks, &told, locale);
    let mut answer = (status, [(CONTENT_TYPE, "text/html; charset=utf-8"), (CACHE_CONTROL, "no-cache")], body).into_response();
    if !seo::is_open(&shell, &config.seo) {
        answer.headers_mut().insert(ROBOTS_HEADER, HeaderValue::from_static(seo::CLOSED));
    }
    answer
}

#[cfg(test)]
mod tests {
    use super::dressed;
    use crate::app::enums::Locale;
    use crate::app::services::shell::{Shell, Words};

    const HTML: &str = "<html lang=\"en\"><head><meta name=\"description\" content=\"old\" /><title>Old</title></head><body><noscript>Needs it.</noscript></body></html>";

    #[test]
    fn the_head_says_what_the_page_is() {
        let shell = Shell { title: Some("Rice <b>".to_owned()), description: Some("A \"grain\"".to_owned()), picture: Some("<link rel=\"preload\" />".to_owned()), words: Words { heading: "Rice".to_owned(), ..Words::default() }, ..Shell::default() };
        let page = dressed(HTML, &shell, &["assets/Food-1.js"], " data-words-en=\"/assets/en-1.js\"", &["<link rel=\"canonical\" />".to_owned()], Locale::Bn);
        assert!(page.starts_with("<html lang=\"bn\" data-words-en=\"/assets/en-1.js\">"));
        assert!(page.contains("<title>Rice &lt;b&gt;</title>") && page.contains("content=\"A &quot;grain&quot;\""));
        assert!(page.contains("<link rel=\"preload\" />") && page.contains("rel=\"modulepreload\" crossorigin href=\"/assets/Food-1.js\""));
        assert!(page.contains("<link rel=\"canonical\" />") && page.contains("<noscript><h1>Rice</h1>Needs it.</noscript>"));
    }

    #[test]
    fn a_page_the_server_knows_nothing_about_stays_as_built() {
        assert_eq!(dressed(HTML, &Shell::default(), &[], "", &[], Locale::En), HTML);
    }
}
