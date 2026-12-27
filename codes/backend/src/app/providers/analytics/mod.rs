//! Where the counts of website and app are passed on to (ANALYTICS_DRIVER): `none` (default), `ga4`, or `http` for any other service.
mod ga4;
mod http;

use crate::app::contracts::{CountSink, VisitCounts};
use crate::app::enums::AnalyticsDriver;
use crate::app::exceptions::AppError;
use crate::config::AnalyticsSection;
use async_trait::async_trait;
use std::sync::Arc;
use std::time::Duration;

/// Nobody waits for the other side, and the queue should not either.
const PATIENCE: Duration = Duration::from_secs(3);

/// Nothing leaves.
pub struct NoSink;

#[async_trait]
impl CountSink for NoSink {
    async fn send(&self, _counts: &VisitCounts) -> Result<(), AppError> {
        Ok(())
    }

    async fn check(&self) -> Result<String, AppError> {
        Ok("nothing is passed on".to_owned())
    }

    fn passes_to(&self) -> Option<&str> {
        None
    }

    fn driver(&self) -> &'static str {
        AnalyticsDriver::None.as_str()
    }
}

fn client() -> Result<reqwest::Client, String> {
    reqwest::Client::builder().timeout(PATIENCE).redirect(reqwest::redirect::Policy::none()).build().map_err(|error| error.to_string())
}

/// What went wrong, without the address: it holds the secret.
fn failure(error: reqwest::Error) -> AppError {
    let why = if error.is_timeout() { "no answer in time" } else if error.is_connect() { "cannot be reached" } else { "the sending failed" };
    AppError::Internal(format!("analytics: {why}"))
}

fn refused(status: reqwest::StatusCode) -> AppError {
    AppError::Internal(format!("analytics: the other side answered {}", status.as_u16()))
}

pub fn make(config: &AnalyticsSection) -> Result<Arc<dyn CountSink>, String> {
    Ok(match config.driver {
        AnalyticsDriver::None => Arc::new(NoSink),
        AnalyticsDriver::Ga4 => Arc::new(ga4::Ga4Sink::new(config, client()?)?),
        AnalyticsDriver::Http => Arc::new(http::HttpSink::new(config, client()?)?),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn section(driver: AnalyticsDriver) -> AnalyticsSection {
        AnalyticsSection { driver, ga4_measurement_id: "G-TEST123".to_owned(), ga4_api_secret: "a-secret".to_owned(), ga4_url: "https://www.google-analytics.com".to_owned(), http_url: "https://counts.example/in".to_owned(), http_token: "a-token".to_owned() }
    }

    #[test]
    fn a_driver_without_its_settings_stops_the_start_and_says_which() {
        let missing = AnalyticsSection { ga4_api_secret: String::new(), http_url: String::new(), ..section(AnalyticsDriver::Ga4) };
        assert!(make(&missing).err().is_some_and(|why| why.contains("ANALYTICS_GA4_API_SECRET")));
        assert!(make(&AnalyticsSection { driver: AnalyticsDriver::Http, ..missing }).err().is_some_and(|why| why.contains("ANALYTICS_HTTP_URL")));
        assert!(make(&section(AnalyticsDriver::Ga4)).is_ok_and(|sink| sink.passes_to() == Some("Google Analytics")));
        assert!(make(&section(AnalyticsDriver::None)).is_ok_and(|sink| sink.passes_to().is_none()));
    }

    #[test]
    fn a_secret_is_never_printed() {
        let words = format!("{:?}", section(AnalyticsDriver::Ga4));
        assert!(!words.contains("a-secret") && !words.contains("a-token"));
    }
}
