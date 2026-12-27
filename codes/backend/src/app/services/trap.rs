//! Addresses that nothing of ours ever calls. The phone app names them (codes/mobile/lib/config/trap.dart), so whoever calls one has taken the app
//! apart. They answer slower each time, with made-up records, and from the third call on that caller gets nothing from the API for a while.
use crate::app::support::secrets::token_hash;
use crate::app::support::throttle::Throttle;
use axum::http::header::{AUTHORIZATION, USER_AGENT};
use axum::http::HeaderMap;
use serde_json::{json, Value};
use std::time::Duration;

const CALLS: u32 = 3;
const WINDOW_SECONDS: i64 = 15 * 60;
const STEP: Duration = Duration::from_millis(400);
const LONGEST: Duration = Duration::from_secs(3);

/// Who calls. Many phones of a mobile network share one address, so the address alone would shut strangers out along with the caller.
pub fn caller(address: &str, headers: &HeaderMap) -> String {
    let said = |name: &str| headers.get(name).and_then(|value| value.to_str().ok()).unwrap_or_default().to_owned();
    format!("trap/{address}|{}|{}|{}", said(USER_AGENT.as_str()), said(AUTHORIZATION.as_str()), said("x-device-id"))
}

/// Any web page can make a visitor's browser ask for an address, so a browser is never counted: nobody is shut out by a page they opened.
pub fn is_browser(headers: &HeaderMap) -> bool {
    headers.contains_key("sec-fetch-mode") || headers.contains_key("sec-fetch-site") || headers.get(USER_AGENT).and_then(|value| value.to_str().ok()).is_some_and(|agent| agent.starts_with("Mozilla/"))
}

/// Notes one call of a trap; how many there were in this window.
pub fn note(throttle: &Throttle, caller: &str) -> u32 {
    throttle.take(caller, u32::MAX, WINDOW_SECONDS);
    throttle.count(caller, WINDOW_SECONDS)
}

pub fn is_shut_out(throttle: &Throttle, caller: &str) -> bool {
    throttle.count(caller, WINDOW_SECONDS) >= CALLS
}

pub fn wait(calls: u32) -> Duration {
    (STEP * calls).min(LONGEST)
}

/// The same records every time for the same address, and none of them real: the emails end in .test, which belongs to nobody.
pub fn records(path: &str) -> Value {
    let made = |number: usize| token_hash(&format!("{path}/{number}"));
    let items: Vec<Value> = (1..=6)
        .map(|number| {
            let word = made(number);
            json!({ "id": 40_000 + number * 37, "email": format!("{}@accounts.test", &word[..9]), "tier": "family", "key": format!("PTH-{}-{}", &word[9..17], &word[17..25]).to_uppercase() })
        })
        .collect();
    json!({ "items": items, "next": Value::Null })
}

#[cfg(test)]
mod tests {
    use super::{caller, is_browser, is_shut_out, note, records, wait};
    use crate::app::support::throttle::Throttle;
    use axum::http::HeaderMap;
    use std::time::Duration;

    fn headers(pairs: &[(&'static str, &str)]) -> HeaderMap {
        pairs.iter().map(|(name, value)| (axum::http::HeaderName::from_static(name), value.parse().expect("header"))).collect()
    }

    #[test]
    fn the_third_call_shuts_the_caller_out_and_nobody_else_at_the_same_address() {
        let throttle = Throttle::default();
        let thief = caller("1.1.1.1", &headers(&[("user-agent", "curl/8")]));
        let person = caller("1.1.1.1", &headers(&[("user-agent", "Pathya/0.1.0 (iPhone)")]));
        assert_eq!((note(&throttle, &thief), note(&throttle, &thief)), (1, 2));
        assert!(!is_shut_out(&throttle, &thief));
        assert_eq!(note(&throttle, &thief), 3);
        assert!(is_shut_out(&throttle, &thief));
        assert!(!is_shut_out(&throttle, &person));
    }

    #[test]
    fn a_browser_is_known_by_what_it_sends() {
        assert!(is_browser(&headers(&[("sec-fetch-mode", "no-cors")])));
        assert!(is_browser(&headers(&[("user-agent", "Mozilla/5.0 (iPhone)")])));
        assert!(!is_browser(&headers(&[("user-agent", "Pathya/0.1.0 (iPhone)")])));
    }

    #[test]
    fn the_records_stay_the_same_and_the_wait_ends() {
        assert_eq!(records("/a"), records("/a"));
        assert_ne!(records("/a"), records("/b"));
        assert_eq!((wait(1), wait(1_000)), (Duration::from_millis(400), Duration::from_secs(3)));
    }
}
