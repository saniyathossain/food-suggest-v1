//! Secrets at rest (payment-gateway keys): AES-256-GCM with APP_KEY (64 hex characters), a fresh random nonce per value.
//! Stored as "v1:<nonce hex>:<ciphertext hex>". Without APP_KEY nothing can be sealed or opened.
use aes_gcm::aead::{Aead, KeyInit};
use aes_gcm::Aes256Gcm;

/// APP_KEY, parsed. Debug never prints it.
#[derive(Clone, Copy)]
pub struct SecretKey(pub [u8; 32]);

impl std::fmt::Debug for SecretKey {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str("SecretKey(..)")
    }
}

pub fn key_from_hex(text: &str) -> Option<[u8; 32]> {
    let bytes = hex::decode(text.trim()).ok()?;
    bytes.try_into().ok()
}

pub fn seal(key: &[u8; 32], plain: &str) -> Option<String> {
    let cipher = Aes256Gcm::new(key.into());
    let nonce: [u8; 12] = rand::random();
    let sealed = cipher.encrypt((&nonce).into(), plain.as_bytes()).ok()?;
    Some(format!("v1:{}:{}", hex::encode(nonce), hex::encode(sealed)))
}

pub fn open(key: &[u8; 32], stored: &str) -> Option<String> {
    let mut parts = stored.splitn(3, ':');
    let (Some("v1"), Some(nonce), Some(body)) = (parts.next(), parts.next(), parts.next()) else { return None };
    let nonce: [u8; 12] = hex::decode(nonce).ok()?.try_into().ok()?;
    let cipher = Aes256Gcm::new(key.into());
    let plain = cipher.decrypt((&nonce).into(), hex::decode(body).ok()?.as_ref()).ok()?;
    String::from_utf8(plain).ok()
}

#[cfg(test)]
mod tests {
    use super::{key_from_hex, open, seal};

    #[test]
    fn sealed_values_open_only_with_their_key() {
        let key = key_from_hex(&"ab".repeat(32)).expect("key");
        let other = key_from_hex(&"cd".repeat(32)).expect("key");
        let sealed = seal(&key, r#"{"app_secret":"x"}"#).expect("seals");
        assert!(sealed.starts_with("v1:"));
        assert_eq!(open(&key, &sealed).as_deref(), Some(r#"{"app_secret":"x"}"#));
        assert!(open(&other, &sealed).is_none());
        assert!(key_from_hex("short").is_none());
    }

    /// Sealed by another AES-256-GCM library in the stored format: gateway keys must survive a crate upgrade.
    #[test]
    fn a_value_sealed_elsewhere_still_opens() {
        let key = key_from_hex(&"ab".repeat(32)).expect("key");
        assert_eq!(open(&key, "v1:000102030405060708090a0b:5b79672e3e48163d275d3cfd5ba00cda879e8e5b7d637509b90e010bd6d440d5eab3").as_deref(), Some(r#"{"app_secret":"x"}"#));
        assert!(open(&key, "v1:0001:00").is_none());
    }
}
