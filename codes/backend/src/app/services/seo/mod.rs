//! What search engines and shared links are told about a page. All of it is made from the catalogue, on the server, and stands in the first
//! answer: nothing has to run for it.
pub mod graph;
pub mod sitemap;
pub mod words;

use crate::app::enums::Locale;
use crate::app::services::shell::{escaped, Shell};
use crate::config::SeoSection;
use graph::{address, block};

/// Shown with a link when the page has no picture of its own (1200 by 630, public/).
const SHARE_PICTURE: &str = "/share.jpg";
const OPEN: &str = "index, follow, max-image-preview:large";
pub const CLOSED: &str = "noindex";

pub struct Told<'a> {
    pub base: &'a str,
    pub locale: Locale,
    pub settings: &'a SeoSection,
}

fn meta(kind: &str, name: &str, content: &str) -> String {
    format!(r#"<meta {kind}="{name}" content="{}" />"#, escaped(content))
}

fn link(rel: &str, extra: &str, href: &str) -> String {
    format!(r#"<link rel="{rel}"{extra} href="{}" />"#, escaped(href))
}

/// Whether search engines may keep this page.
pub fn is_open(shell: &Shell, settings: &SeoSection) -> bool {
    settings.is_open && shell.path.is_some()
}

/// The lines for the head, one tag each.
pub fn head_of(shell: &Shell, told: &Told<'_>) -> Vec<String> {
    let Some(path) = shell.path.as_deref().filter(|_| told.settings.is_open) else {
        return vec![meta("name", "robots", CLOSED)];
    };
    let own = address(told.base, path, told.locale);
    let (title, description) = (shell.title.as_deref().unwrap_or_default(), shell.description.as_deref().unwrap_or_default());
    let image = format!("{}{}", told.base, shell.image.as_deref().unwrap_or(SHARE_PICTURE));
    let (locale, other) = if told.locale == Locale::Bn { ("bn_BD", "en_US") } else { ("en_US", "bn_BD") };
    let mut lines = vec![
        meta("name", "robots", OPEN),
        link("canonical", "", &own),
        link("alternate", r#" hreflang="en""#, &address(told.base, path, Locale::En)),
        link("alternate", r#" hreflang="bn""#, &address(told.base, path, Locale::Bn)),
        link("alternate", r#" hreflang="x-default""#, &address(told.base, path, Locale::En)),
        meta("property", "og:site_name", "Pathya"),
        meta("property", "og:type", if shell.is_article { "article" } else { "website" }),
        meta("property", "og:title", title),
        meta("property", "og:description", description),
        meta("property", "og:url", &own),
        meta("property", "og:image", &image),
        meta("property", "og:locale", locale),
        meta("property", "og:locale:alternate", other),
        meta("name", "twitter:card", "summary_large_image"),
    ];
    if path == "/" {
        let codes = [("google-site-verification", &told.settings.google_verification), ("msvalidate.01", &told.settings.bing_verification)];
        lines.extend(codes.into_iter().filter(|(_, code)| !code.is_empty()).map(|(name, code)| meta("name", name, code)));
    }
    if !shell.graph.is_empty() {
        lines.push(format!(r#"<script type="application/ld+json">{}</script>"#, block(&shell.graph)));
    }
    lines
}

/// The page in plain words, for whoever runs no JavaScript.
pub fn plain_words(shell: &Shell, locale: Locale) -> String {
    let words = &shell.words;
    let heading = format!("<h1>{}</h1>", escaped(&words.heading));
    let lines: String = words.lines.iter().map(|line| format!("<p>{}</p>", escaped(line))).collect();
    let links: String = words.links.iter().map(|(name, path)| format!(r#"<li><a href="{}">{}</a></li>"#, escaped(&address("", path, locale)), escaped(name))).collect();
    format!("{heading}{lines}{}", if links.is_empty() { String::new() } else { format!("<ul>{links}</ul>") })
}

pub fn robots(base: &str, settings: &SeoSection) -> String {
    if !settings.is_open {
        return "User-agent: *\nDisallow: /\n".to_owned();
    }
    // a search engine draws a page by running the app, and the app reads the public API: that has to stay open
    let closed = ["/admin", "/api/v1/admin/", "/api/v1/auth/", "/api/v1/billing/", "/api/v1/me/", "/api/v1/me$", "/api/v1/app/"];
    let lines: String = closed.iter().map(|path| format!("Disallow: {path}\n")).collect();
    format!("User-agent: *\nAllow: /\n{lines}\nSitemap: {base}/sitemap.xml\n")
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::app::services::shell::Words;

    fn settings(is_open: bool) -> SeoSection {
        SeoSection { is_open, google_verification: "abc\"><script>".to_owned(), bing_verification: String::new() }
    }

    fn head(shell: &Shell, is_open: bool) -> String {
        head_of(shell, &Told { base: "https://pathya.example", locale: Locale::Bn, settings: &settings(is_open) }).join("\n")
    }

    fn front() -> Shell {
        Shell { path: Some("/".to_owned()), title: Some("A <b>".to_owned()), ..Shell::default() }
    }

    #[test]
    fn an_open_page_names_its_address_in_each_language() {
        let head = head(&front(), true);
        assert!(head.contains(r#"<link rel="canonical" href="https://pathya.example/?lang=bn" />"#));
        assert!(head.contains(r#"hreflang="x-default" href="https://pathya.example/" />"#));
        assert!(head.contains(r#"content="A &lt;b&gt;""#) && head.contains("https://pathya.example/share.jpg"));
        assert!(head.contains("google-site-verification") && !head.contains("<script>") && !head.contains("msvalidate"));
    }

    #[test]
    fn a_page_of_ones_own_and_a_test_server_stay_out() {
        assert_eq!(head(&Shell::default(), true), r#"<meta name="robots" content="noindex" />"#);
        assert_eq!(head(&front(), false), r#"<meta name="robots" content="noindex" />"#);
        assert!(robots("https://pathya.example", &settings(false)).contains("Disallow: /\n"));
    }

    #[test]
    fn the_public_api_may_be_read_by_those_who_draw_the_page() {
        let text = robots("https://pathya.example", &settings(true));
        assert!(!text.contains("Disallow: /api/\n") && !text.contains("Disallow: /api/v1/\n"));
        for closed in ["/admin", "/api/v1/me/", "/api/v1/auth/"] {
            assert!(text.contains(&format!("Disallow: {closed}\n")), "{closed}");
        }
    }

    #[test]
    fn plain_words_cannot_become_tags() {
        let shell = Shell { words: Words { heading: "<i>".to_owned(), lines: vec!["a & b".to_owned()], links: vec![("\"x\"".to_owned(), "/food/rice".to_owned())] }, ..Shell::default() };
        assert_eq!(plain_words(&shell, Locale::Bn), "<h1>&lt;i&gt;</h1><p>a &amp; b</p><ul><li><a href=\"/food/rice?lang=bn\">&quot;x&quot;</a></li></ul>");
    }
}
