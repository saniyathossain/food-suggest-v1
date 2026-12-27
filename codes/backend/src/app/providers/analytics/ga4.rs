//! Google Analytics 4 over its Measurement Protocol, from the server: no script of Google's on the page, no package in the app, and Google sees
//! the address of our server, never a visitor's.
use super::{failure, refused};
use crate::app::contracts::{CountSink, CountedLine, VisitCounts};
use crate::app::enums::{AnalyticsDriver, AppEventKind, AppPlatform};
use crate::app::exceptions::AppError;
use crate::config::AnalyticsSection;
use async_trait::async_trait;
use reqwest::header::CONTENT_TYPE;
use serde_json::{json, Map, Value};

/// Google takes this many events in one call.
const MOST_EVENTS: usize = 25;
/// A page opened again and again in one sending is not told more often than this.
const MOST_REPEATS: i32 = 10;

pub struct Ga4Sink {
    http: reqwest::Client,
    id: String,
    secret: String,
    url: String,
}

/// `opened` is Google's own word for something else; the pages are its `page_view`, so that its reports of pages work.
fn name_of(kind: AppEventKind) -> &'static str {
    match kind {
        AppEventKind::Screen => "page_view",
        AppEventKind::Opened => "visit_opened",
        AppEventKind::SignedUp => "sign_up",
        other => other.word(),
    }
}

fn event_of(line: &CountedLine, platform: AppPlatform, session: &str) -> Value {
    let mut said = Map::from_iter([("session_id".to_owned(), json!(session)), ("engagement_time_msec".to_owned(), json!(1)), ("platform_kind".to_owned(), json!(platform.word()))]);
    if let Some(screen) = line.screen {
        // the kind of page stands where Google expects an address and a title
        said.insert("page_title".to_owned(), json!(screen.word()));
        said.insert("page_location".to_owned(), json!(format!("https://pages.invalid/{}", screen.word())));
    }
    if let Some(grade) = line.grade {
        said.insert("grade".to_owned(), json!(grade.word()));
    }
    if line.name != AppEventKind::Screen && line.count > 1 {
        said.insert("times".to_owned(), json!(line.count));
    }
    json!({ "name": name_of(line.name), "params": said })
}

/// Google wants a session as digits: the visit's number, folded.
fn session_of(visit: &str) -> String {
    visit.bytes().fold(7_u64, |sum, byte| sum.wrapping_mul(31).wrapping_add(u64::from(byte)) % 10_000_000_000).to_string()
}

/// The bodies of the calls for one visit's counts.
fn bodies(counts: &VisitCounts) -> Vec<Value> {
    let session = session_of(&counts.visit);
    let events: Vec<Value> = counts
        .lines
        .iter()
        .flat_map(|line| {
            let times = if line.name == AppEventKind::Screen { line.count.clamp(1, MOST_REPEATS) } else { 1 };
            (0..times).map(|_| event_of(line, counts.platform, &session)).collect::<Vec<_>>()
        })
        .collect();
    events
        .chunks(MOST_EVENTS)
        .map(|part| json!({ "client_id": counts.visit, "consent": { "ad_user_data": "DENIED", "ad_personalization": "DENIED" }, "events": part }))
        .collect()
}

impl Ga4Sink {
    pub fn new(config: &AnalyticsSection, http: reqwest::Client) -> Result<Self, String> {
        for (value, name) in [(&config.ga4_measurement_id, "ANALYTICS_GA4_MEASUREMENT_ID"), (&config.ga4_api_secret, "ANALYTICS_GA4_API_SECRET")] {
            if value.is_empty() {
                return Err(format!("{name} is needed when ANALYTICS_DRIVER=ga4"));
            }
        }
        Ok(Self { http, id: config.ga4_measurement_id.clone(), secret: config.ga4_api_secret.clone(), url: config.ga4_url.clone() })
    }

    async fn post(&self, place: &str, body: &Value) -> Result<reqwest::Response, AppError> {
        let answer = self
            .http
            .post(format!("{}{place}", self.url))
            .query(&[("measurement_id", self.id.as_str()), ("api_secret", self.secret.as_str())])
            .header(CONTENT_TYPE, "application/json")
            .body(body.to_string())
            .send()
            .await
            .map_err(failure)?;
        if answer.status().is_success() { Ok(answer) } else { Err(refused(answer.status())) }
    }
}

#[async_trait]
impl CountSink for Ga4Sink {
    async fn send(&self, counts: &VisitCounts) -> Result<(), AppError> {
        for body in bodies(counts) {
            self.post("/mp/collect", &body).await?;
        }
        Ok(())
    }

    /// Google's testing address says what is wrong with an event and counts nothing. It does not look at the secret, so the answer says so.
    async fn check(&self) -> Result<String, AppError> {
        let line = CountedLine { name: AppEventKind::Opened, screen: None, grade: None, count: 1 };
        let trial = VisitCounts { visit: "pathya-test".to_owned(), platform: AppPlatform::Web, lines: vec![line] };
        let body = bodies(&trial).into_iter().next().unwrap_or_default();
        let words = self.post("/debug/mp/collect", &body).await?.text().await.map_err(failure)?;
        let said: Value = serde_json::from_str(&words).unwrap_or_default();
        let wrong: Vec<&str> = said["validationMessages"].as_array().into_iter().flatten().filter_map(|item| item["description"].as_str()).collect();
        if wrong.is_empty() {
            return Ok("Google takes the events. It does not check the API secret here: look at Realtime in Google Analytics too.".to_owned());
        }
        Err(AppError::Internal(format!("analytics: {}", wrong.join("; "))))
    }

    fn passes_to(&self) -> Option<&str> {
        Some("Google Analytics")
    }

    fn driver(&self) -> &'static str {
        AnalyticsDriver::Ga4.as_str()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::app::enums::{AppGrade, AppScreen};

    fn line(name: AppEventKind, screen: Option<AppScreen>, grade: Option<AppGrade>, count: i32) -> CountedLine {
        CountedLine { name, screen, grade, count }
    }

    #[test]
    fn every_page_opened_is_a_view_and_a_long_list_is_split() {
        let lines = vec![line(AppEventKind::Screen, Some(AppScreen::Condition), None, 3), line(AppEventKind::SpeedPaint, Some(AppScreen::Food), Some(AppGrade::Poor), 2), line(AppEventKind::Screen, Some(AppScreen::Food), None, 900), line(AppEventKind::Screen, Some(AppScreen::Bmi), None, 900), line(AppEventKind::Screen, Some(AppScreen::Read), None, 900)];
        let sent = bodies(&VisitCounts { visit: "5f0c2f52".to_owned(), platform: AppPlatform::Web, lines });
        assert_eq!(sent.iter().map(|body| body["events"].as_array().map_or(0, Vec::len)).collect::<Vec<_>>(), [25, 9]);
        assert_eq!(sent[0]["events"][0]["name"], "page_view");
        assert_eq!(sent[0]["events"][0]["params"]["page_title"], "condition");
        assert_eq!((&sent[0]["events"][3]["params"]["grade"], &sent[0]["events"][3]["params"]["times"]), (&json!("poor"), &json!(2)));
        assert_eq!(sent[0]["consent"]["ad_personalization"], "DENIED");
    }

    /// The whole of what can leave: the visit's number and words out of closed lists.
    #[test]
    fn nothing_leaves_but_closed_words_and_the_visits_number() {
        let every = AppEventKind::ALL.iter().flat_map(|name| AppScreen::ALL.iter().map(move |screen| line(*name, name.names_screen().then_some(*screen), name.is_graded().then_some(AppGrade::Fair), 1)));
        let allowed = ["client_id", "consent", "ad_user_data", "ad_personalization", "events", "name", "params", "session_id", "engagement_time_msec", "platform_kind", "page_title", "page_location", "grade", "times"];
        fn keys(value: &Value, found: &mut Vec<String>) {
            match value {
                Value::Object(fields) => fields.iter().for_each(|(key, inner)| {
                    found.push(key.clone());
                    keys(inner, found);
                }),
                Value::Array(items) => items.iter().for_each(|inner| keys(inner, found)),
                _ => {}
            }
        }
        for body in bodies(&VisitCounts { visit: "5f0c2f52".to_owned(), platform: AppPlatform::Ios, lines: every.collect() }) {
            let mut found = Vec::new();
            keys(&body, &mut found);
            assert!(found.iter().all(|key| allowed.contains(&key.as_str())), "{found:?}");
        }
    }
}
