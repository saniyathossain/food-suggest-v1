//! The same counts as plain JSON to any address, for a service that has no driver of its own.
use super::{failure, refused};
use crate::app::contracts::{CountSink, CountedLine, VisitCounts};
use crate::app::enums::{AnalyticsDriver, AppEventKind, AppPlatform};
use crate::app::exceptions::AppError;
use crate::config::AnalyticsSection;
use async_trait::async_trait;
use reqwest::header::CONTENT_TYPE;
use serde_json::{json, Value};

pub struct HttpSink {
    http: reqwest::Client,
    url: String,
    /// told to people as the name of the service
    host: String,
    token: String,
}

fn body_of(counts: &VisitCounts) -> Value {
    let events: Vec<Value> = counts
        .lines
        .iter()
        .map(|line| json!({ "name": line.name.word(), "screen": line.screen.map(|screen| screen.word()), "grade": line.grade.map(|grade| grade.word()), "count": line.count }))
        .collect();
    json!({ "visit": counts.visit, "platform": counts.platform.word(), "events": events })
}

impl HttpSink {
    pub fn new(config: &AnalyticsSection, http: reqwest::Client) -> Result<Self, String> {
        let address = reqwest::Url::parse(&config.http_url).ok().filter(|address| matches!(address.scheme(), "http" | "https"));
        let Some(host) = address.as_ref().and_then(|address| address.host_str()) else {
            return Err("ANALYTICS_HTTP_URL must be an address when ANALYTICS_DRIVER=http".to_owned());
        };
        Ok(Self { http, host: host.to_owned(), url: config.http_url.clone(), token: config.http_token.clone() })
    }
}

#[async_trait]
impl CountSink for HttpSink {
    async fn send(&self, counts: &VisitCounts) -> Result<(), AppError> {
        let mut call = self.http.post(&self.url).header(CONTENT_TYPE, "application/json").body(body_of(counts).to_string());
        if !self.token.is_empty() {
            call = call.bearer_auth(&self.token);
        }
        let answer = call.send().await.map_err(failure)?;
        if answer.status().is_success() { Ok(()) } else { Err(refused(answer.status())) }
    }

    async fn check(&self) -> Result<String, AppError> {
        let line = CountedLine { name: AppEventKind::Opened, screen: None, grade: None, count: 1 };
        self.send(&VisitCounts { visit: "pathya-test".to_owned(), platform: AppPlatform::Web, lines: vec![line] }).await?;
        Ok("The address took one test event.".to_owned())
    }

    fn passes_to(&self) -> Option<&str> {
        Some(&self.host)
    }

    fn driver(&self) -> &'static str {
        AnalyticsDriver::Http.as_str()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::app::enums::AppScreen;

    #[test]
    fn the_body_holds_kinds_and_numbers_only() {
        let lines = vec![CountedLine { name: AppEventKind::Screen, screen: Some(AppScreen::Medicine), grade: None, count: 2 }];
        let body = body_of(&VisitCounts { visit: "v".to_owned(), platform: AppPlatform::Android, lines });
        assert_eq!(body, json!({ "visit": "v", "platform": "android", "events": [{ "name": "screen", "screen": "medicine", "grade": null, "count": 2 }] }));
    }
}
