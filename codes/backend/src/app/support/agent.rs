//! What a browser or the phone app says of itself, in words a person knows their own device by: "Chrome · Windows", "iPhone".

/// The first one found counts: Edge and Opera also call themselves Chrome, and Chrome also calls itself Safari.
const BROWSERS: [(&str, &str); 9] = [
    ("Edg", "Edge"),
    ("OPR/", "Opera"),
    ("SamsungBrowser/", "Samsung Internet"),
    ("FxiOS/", "Firefox"),
    ("Firefox/", "Firefox"),
    ("CriOS/", "Chrome"),
    ("Chrome/", "Chrome"),
    ("Version/", "Safari"),
    ("Safari/", "Safari"),
];

/// An iPhone also says "Mac OS X", and Android also says "Linux".
const SYSTEMS: [(&str, &str); 7] =
    [("iPhone", "iPhone"), ("iPad", "iPad"), ("Android", "Android"), ("Windows", "Windows"), ("CrOS", "ChromeOS"), ("Macintosh", "Mac"), ("Linux", "Linux")];

fn first(agent: &str, list: &[(&str, &'static str)]) -> Option<&'static str> {
    list.iter().find(|(mark, _)| agent.contains(mark)).map(|(_, name)| *name)
}

pub fn agent_words(agent: &str) -> String {
    let system = first(agent, &SYSTEMS);
    if agent.starts_with("Pathya/") {
        return system.unwrap_or("Pathya").to_owned();
    }
    match (first(agent, &BROWSERS), system) {
        (Some(browser), Some(system)) => format!("{browser} · {system}"),
        (Some(name), None) | (None, Some(name)) => name.to_owned(),
        // a program: its name without the version
        (None, None) => agent.split(['/', ' ']).next().unwrap_or_default().chars().take(40).collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::agent_words;

    #[test]
    fn a_browser_is_called_by_its_name_and_system() {
        let engine = "AppleWebKit/537.36 (KHTML, like Gecko)";
        let phone = "Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko)";
        for (agent, words) in [
            (format!("Mozilla/5.0 (Windows NT 10.0; Win64; x64) {engine} Chrome/140.0.0.0 Safari/537.36"), "Chrome · Windows"),
            (format!("Mozilla/5.0 (Windows NT 10.0; Win64; x64) {engine} Chrome/140.0.0.0 Safari/537.36 Edg/140.0.0.0"), "Edge · Windows"),
            (format!("Mozilla/5.0 (Linux; Android 15; SM-A155F) {engine} SamsungBrowser/27.0 Chrome/125.0.0.0 Mobile Safari/537.36"), "Samsung Internet · Android"),
            ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/19.0 Safari/605.1.15".to_owned(), "Safari · Mac"),
            (format!("{phone} CriOS/140.0 Mobile/15E148 Safari/604.1"), "Chrome · iPhone"),
            ("Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0".to_owned(), "Firefox · Linux"),
        ] {
            assert_eq!(agent_words(&agent), words, "{agent}");
        }
    }

    #[test]
    fn the_app_and_programs_have_a_name_too() {
        assert_eq!(agent_words("Pathya/0.1.0 (iPhone)"), "iPhone");
        assert_eq!(agent_words("Pathya/0.1.0 (Android)"), "Android");
        assert_eq!(agent_words("Pathya/0.1.0 (other)"), "Pathya");
        assert_eq!(agent_words("curl/8.7.1"), "curl");
        assert_eq!(agent_words(""), "");
    }
}
