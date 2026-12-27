//! The settings the phone app reads at start: what may be saved, and what the app is told. They can only make the app stricter than its
//! build: nothing here can name a server, allow plain http or open the debug tools.
use crate::app::dtos::app::{AppConfigDto, AppEventDto, AppSettingsDto};
use crate::app::enums::{AppEventKind, Locale};
use crate::app::exceptions::AppError;
use std::collections::BTreeMap;

const MOST_NOTICE: usize = 200;
const MOST_LINK: usize = 300;
/// Most events in one sending, and the most one line may say.
const MOST_EVENTS: usize = 50;
const MOST_COUNT: i32 = 1000;

/// "1.12.3" as three numbers; None when it is written another way.
pub fn version(text: &str) -> Option<[u16; 3]> {
    let mut parts = text.split('.').map(|part| {
        let is_plain = (1..=3).contains(&part.len()) && part.bytes().all(|byte| byte.is_ascii_digit()) && (part.len() == 1 || !part.starts_with('0'));
        is_plain.then(|| part.parse::<u16>().ok()).flatten()
    });
    let found = [parts.next()??, parts.next()??, parts.next()??];
    parts.next().is_none().then_some(found)
}

fn link_is_good(link: Option<&str>, host: Option<&str>) -> bool {
    let Some(link) = link else { return true };
    let Some(rest) = link.strip_prefix("https://") else { return false };
    let named = rest.split(['/', '?', '#']).next().unwrap_or_default();
    let is_host = named.contains('.') && named.bytes().all(|byte| byte.is_ascii_alphanumeric() || matches!(byte, b'.' | b'-'));
    link.len() <= MOST_LINK && !link.contains(char::is_whitespace) && is_host && host.is_none_or(|wanted| named == wanted)
}

/// Everything wrong with what the admin wrote, field by field.
pub fn check(settings: &AppSettingsDto) -> Result<(), AppError> {
    let within = |value: i32, least: i32, most: i32| (least..=most).contains(&value);
    let (least, latest) = (version(&settings.min_version), version(&settings.latest_version));
    let counting = &settings.counting;
    let notice = [settings.notice_en.trim(), settings.notice_bn.trim()];
    let rules = [
        ("min_version", least.is_some(), "write a version as 1.2.3"),
        ("latest_version", latest.is_some(), "write a version as 1.2.3"),
        ("min_version", least.is_none() || latest.is_none() || least <= latest, "the oldest allowed version cannot be newer than the latest"),
        ("app_store", link_is_good(settings.links.app_store.as_deref(), Some("apps.apple.com")), "an https link to apps.apple.com"),
        ("play_store", link_is_good(settings.links.play_store.as_deref(), Some("play.google.com")), "an https link to play.google.com"),
        ("privacy", link_is_good(settings.links.privacy.as_deref(), None), "an https link"),
        ("request_timeout_ms", within(settings.request_timeout_ms, 3_000, 60_000), "3000 to 60000"),
        ("batch", within(counting.batch, 1, 50), "1 to 50"),
        ("every_seconds", within(counting.every_seconds, 30, 3_600), "30 to 3600"),
        ("keep", within(counting.keep, 50, 1_000), "50 to 1000"),
        ("lock_after_minutes", within(settings.security.lock_after_minutes, 0, 1_440), "0 to 1440"),
        ("notice_en", notice.iter().all(|words| words.chars().count() <= MOST_NOTICE), "at most 200 characters"),
        ("notice_bn", notice[0].is_empty() == notice[1].is_empty(), "write the notice in both languages, or in none"),
    ];
    let wrong: BTreeMap<String, String> = rules.iter().filter(|(_, is_good, _)| !is_good).map(|(field, _, why)| ((*field).to_owned(), (*why).to_owned())).collect();
    if wrong.is_empty() { Ok(()) } else { Err(AppError::Validation(wrong)) }
}

/// What the app gets, in the reader's language.
pub fn told(settings: AppSettingsDto, locale: Locale) -> AppConfigDto {
    let notice = if locale == Locale::Bn { settings.notice_bn } else { settings.notice_en };
    AppConfigDto {
        min_version: settings.min_version,
        latest_version: settings.latest_version,
        links: settings.links,
        request_timeout_ms: settings.request_timeout_ms,
        features: settings.features,
        counting: settings.counting,
        notice: Some(notice.trim().to_owned()).filter(|words| !words.is_empty()),
        security: settings.security,
    }
}

/// A version is counted by its name only while it is one we shipped, so that nobody can fill the table with made-up ones.
pub fn counted_version(settings: &AppSettingsDto, given: &str) -> String {
    let (Some(found), Some(least), Some(latest)) = (version(given), version(&settings.min_version), version(&settings.latest_version)) else { return String::new() };
    if (least..=latest).contains(&found) { given.to_owned() } else { String::new() }
}

/// Refuses a sending that is too long or says something odd.
pub fn check_events(events: &[AppEventDto]) -> Result<(), AppError> {
    let is_good = |event: &AppEventDto| (1..=MOST_COUNT).contains(&event.count) && event.screen.is_some() == (event.name == AppEventKind::Screen);
    if events.is_empty() || events.len() > MOST_EVENTS || !events.iter().all(is_good) {
        return Err(AppError::field("events", "1 to 50 events, each with a count of 1 to 1000; only `screen` names a screen"));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{check, check_events, counted_version, told, version};
    use crate::app::dtos::app::{AppEventDto, AppSettingsDto};
    use crate::app::enums::{AppEventKind, AppScreen, Locale};
    use crate::app::exceptions::AppError;

    fn wrong(settings: &AppSettingsDto) -> Vec<String> {
        match check(settings) {
            Err(AppError::Validation(fields)) => fields.into_keys().collect(),
            _ => Vec::new(),
        }
    }

    #[test]
    fn versions_are_read_strictly_and_compared_as_numbers() {
        assert!(version("1.10.0") > version("1.9.9"));
        for bad in ["", "1", "1.2", "1.2.3.4", "1.2.x", "01.2.3", "1.2.-3", "1..3", "1.2.3 "] {
            assert!(version(bad).is_none(), "{bad}");
        }
    }

    #[test]
    fn the_defaults_may_be_saved_and_an_older_row_still_reads() {
        assert!(check(&AppSettingsDto::default()).is_ok());
        let old: AppSettingsDto = serde_json::from_str(r#"{"latest_version":"0.2.0","gone":1}"#).expect("reads");
        assert_eq!((old.latest_version.as_str(), old.min_version.as_str(), old.request_timeout_ms), ("0.2.0", "0.1.0", 15_000));
    }

    #[test]
    fn values_outside_their_limits_are_named() {
        let mut settings = AppSettingsDto { min_version: "2.0.0".to_owned(), latest_version: "1.0.0".to_owned(), request_timeout_ms: 1, notice_en: "Back at 6".to_owned(), ..AppSettingsDto::default() };
        settings.links.app_store = Some("https://apps.apple.com.evil.example/app".to_owned());
        settings.links.play_store = Some("https://play.google.com@evil.example/app".to_owned());
        settings.links.privacy = Some("http://pathya.example/privacy".to_owned());
        assert_eq!(wrong(&settings), ["app_store", "min_version", "notice_bn", "play_store", "privacy", "request_timeout_ms"]);
        let mut good = AppSettingsDto::default();
        good.links.app_store = Some("https://apps.apple.com/bd/app/id1".to_owned());
        good.links.privacy = Some("https://pathya.example/privacy".to_owned());
        assert!(check(&good).is_ok());
    }

    #[test]
    fn the_app_hears_one_language_and_no_empty_notice() {
        let settings = AppSettingsDto { notice_en: "Back at 6".to_owned(), notice_bn: "৬টায় ফিরব".to_owned(), ..AppSettingsDto::default() };
        assert_eq!(told(settings, Locale::Bn).notice.as_deref(), Some("৬টায় ফিরব"));
        assert!(told(AppSettingsDto::default(), Locale::En).notice.is_none());
    }

    #[test]
    fn only_shipped_versions_and_sensible_events_are_counted() {
        let settings = AppSettingsDto { latest_version: "0.3.0".to_owned(), ..AppSettingsDto::default() };
        assert_eq!(counted_version(&settings, "0.2.4"), "0.2.4");
        assert_eq!(counted_version(&settings, "0.4.0"), "");
        assert_eq!(counted_version(&settings, "x"), "");
        let event = |name, screen, count| AppEventDto { name, screen, count };
        assert!(check_events(&[event(AppEventKind::Screen, Some(AppScreen::Foods), 3), event(AppEventKind::Opened, None, 1)]).is_ok());
        assert!(check_events(&[event(AppEventKind::Opened, Some(AppScreen::Foods), 1)]).is_err());
        assert!(check_events(&[event(AppEventKind::Screen, None, 1)]).is_err());
        assert!(check_events(&[event(AppEventKind::Opened, None, 0)]).is_err());
        assert!(check_events(&[]).is_err());
    }
}
