//! The built app's list of files (Vite's `.vite/manifest.json`): which files a page's code needs, so the page head can ask for all of them
//! at once. Without it the browser finds a page's code only after the app has run, and that code's own parts only after that.
use serde::Deserialize;
use std::collections::{BTreeMap, BTreeSet};
use std::path::Path;

const ENTRY: &str = "index.html";

#[derive(Debug, Deserialize)]
struct Chunk {
    file: String,
    #[serde(default)]
    imports: Vec<String>,
}

#[derive(Debug, Default)]
pub struct Bundle {
    chunks: BTreeMap<String, Chunk>,
}

impl Bundle {
    /// An unreadable or missing list only loses the early requests, never the page.
    pub fn read(web_root: &str) -> Self {
        let text = std::fs::read_to_string(Path::new(web_root).join(".vite/manifest.json")).unwrap_or_default();
        Self::parse(&text)
    }

    pub fn parse(text: &str) -> Self {
        Self { chunks: serde_json::from_str(text).unwrap_or_default() }
    }

    fn gather<'bundle>(&'bundle self, key: &'bundle str, found: &mut BTreeSet<&'bundle str>) {
        if !found.insert(key) {
            return;
        }
        for import in self.chunks.get(key).into_iter().flat_map(|chunk| &chunk.imports) {
            self.gather(import, found);
        }
    }

    /// The one file a module is built into.
    pub fn file_of(&self, module: &str) -> Option<&str> {
        self.chunks.get(module).map(|chunk| chunk.file.as_str())
    }

    /// The files of a page's module that the app's first file does not already bring.
    pub fn files_of(&self, module: &str) -> Vec<&str> {
        let mut first = BTreeSet::new();
        self.gather(ENTRY, &mut first);
        let mut own = BTreeSet::new();
        self.gather(module, &mut own);
        own.difference(&first).filter_map(|key| self.chunks.get(*key)).map(|chunk| chunk.file.as_str()).filter(|file| file.ends_with(".js")).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::Bundle;

    const LIST: &str = r#"{
        "index.html": { "file": "assets/index-1.js", "imports": ["_react.js"], "isEntry": true },
        "_react.js": { "file": "assets/react-1.js" },
        "_kit.js": { "file": "assets/kit-1.js", "imports": ["_react.js", "index.html"] },
        "src/pages/Food.tsx": { "file": "assets/Food-1.js", "imports": ["index.html", "_kit.js"] }
    }"#;

    #[test]
    fn a_page_asks_for_its_own_files_and_their_parts_once() {
        assert_eq!(Bundle::parse(LIST).files_of("src/pages/Food.tsx"), vec!["assets/kit-1.js", "assets/Food-1.js"]);
    }

    #[test]
    fn a_module_is_found_by_its_source() {
        assert_eq!(Bundle::parse(LIST).file_of("src/pages/Food.tsx"), Some("assets/Food-1.js"));
        assert_eq!(Bundle::parse(LIST).file_of("src/lang/en.ts"), None);
    }

    #[test]
    fn without_a_list_or_a_module_nothing_is_asked_for() {
        assert!(Bundle::parse("").files_of("src/pages/Food.tsx").is_empty());
        assert!(Bundle::parse(LIST).files_of("").is_empty());
    }
}
