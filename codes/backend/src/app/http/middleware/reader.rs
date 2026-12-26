use crate::app::enums::Locale;
use crate::app::support::refusals::speaking;
use axum::extract::Request;
use axum::http::header::ACCEPT_LANGUAGE;
use axum::middleware::Next;
use axum::response::Response;

/// The reader's language for a refusal (support/refusals.rs): `?lang=` when the address carries it, else the first of `Accept-Language`
/// (the web app sends the chosen language with everything it writes).
fn language_of(request: &Request) -> Locale {
    let asked = request.uri().query().and_then(|query| query.split('&').find_map(|pair| pair.strip_prefix("lang=")));
    let header = request.headers().get(ACCEPT_LANGUAGE).and_then(|value| value.to_str().ok());
    let first = header.and_then(|value| value.split([',', '-', ';']).next());
    Locale::parse(asked.or(first), Locale::En)
}

pub async fn reader_language(request: Request, next: Next) -> Response {
    let locale = language_of(&request);
    speaking(locale, next.run(request)).await
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::body::Body;

    fn language(address: &str, header: Option<&str>) -> Locale {
        let mut request = Request::builder().uri(address);
        if let Some(value) = header {
            request = request.header(ACCEPT_LANGUAGE, value);
        }
        language_of(&request.body(Body::empty()).expect("a request"))
    }

    #[test]
    fn the_address_wins_over_the_header() {
        assert_eq!(language("/api/v1/foods?q=a&lang=bn", Some("en")), Locale::Bn);
        assert_eq!(language("/api/v1/foods?lang=en", Some("bn")), Locale::En);
        assert_eq!(language("/api/v1/me", Some("bn-BD,en;q=0.8")), Locale::Bn);
        assert_eq!(language("/api/v1/me", None), Locale::En);
    }
}
