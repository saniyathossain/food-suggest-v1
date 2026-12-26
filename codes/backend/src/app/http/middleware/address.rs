//! Where a request came from. Behind a proxy the connection is the proxy's own, so TRUSTED_PROXIES says how many of them stand in
//! front: the address is then read that many steps from the right of X-Forwarded-For. What a client writes further left is ignored.
use crate::bootstrap::AppState;
use axum::extract::{ConnectInfo, FromRequestParts};
use axum::http::request::Parts;
use axum::http::HeaderMap;
use std::convert::Infallible;
use std::net::{IpAddr, SocketAddr};

pub struct ClientAddress(pub String);

fn forwarded(headers: &HeaderMap, proxies: usize) -> Option<IpAddr> {
    let hops: Vec<&str> = headers.get_all("x-forwarded-for").iter().filter_map(|value| value.to_str().ok()).flat_map(|value| value.split(',')).map(str::trim).collect();
    let place = hops.len().checked_sub(proxies)?;
    hops.get(place)?.parse().ok()
}

impl FromRequestParts<AppState> for ClientAddress {
    type Rejection = Infallible;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Self::Rejection> {
        let peer = parts.extensions.get::<ConnectInfo<SocketAddr>>().map(|info| info.0.ip());
        let proxies = state.config.app.trusted_proxies;
        let address = if proxies > 0 { forwarded(&parts.headers, proxies).or(peer) } else { peer };
        Ok(Self(address.map_or_else(|| "unknown".to_owned(), |ip| ip.to_string())))
    }
}

#[cfg(test)]
mod tests {
    use super::forwarded;
    use axum::http::HeaderMap;

    #[test]
    fn only_what_our_own_proxies_wrote_is_read() {
        let mut headers = HeaderMap::new();
        headers.insert("x-forwarded-for", "6.6.6.6, 203.0.113.9, 10.0.0.2".parse().expect("header"));
        assert_eq!(forwarded(&headers, 1).map(|ip| ip.to_string()).as_deref(), Some("10.0.0.2"));
        assert_eq!(forwarded(&headers, 2).map(|ip| ip.to_string()).as_deref(), Some("203.0.113.9"));
        assert!(forwarded(&headers, 4).is_none());
        assert!(forwarded(&HeaderMap::new(), 1).is_none());
    }
}
