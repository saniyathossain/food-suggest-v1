//! Passwords (Argon2id, salted) and random tokens (32 bytes from a cryptographic generator the OS seeds, hex). Only a token's SHA-256 is ever stored.
use argon2::password_hash::{PasswordHasher, PasswordVerifier};
use argon2::Argon2;
use sha2::{Digest, Sha256};
use std::sync::OnceLock;
use tokio::sync::Semaphore;
use tokio::task::spawn_blocking;

/// Each password takes 19 MB and a good part of a processor for its moment: a crowd at the sign-in waits its turn.
static TURNS: Semaphore = Semaphore::const_new(2);

fn hash_password(password: &str) -> Option<String> {
    Argon2::default().hash_password(password.as_bytes()).ok().map(|hash| hash.to_string())
}

fn verify_password(password: &str, stored: &str) -> bool {
    Argon2::default().verify_password(password.as_bytes(), stored).is_ok()
}

/// Hashes a new password beside the threads that answer requests, so nobody else waits for it.
pub async fn hash_aside(password: &str) -> Option<String> {
    let password = password.to_owned();
    let _turn = TURNS.acquire().await.ok()?;
    spawn_blocking(move || hash_password(&password)).await.ok().flatten()
}

/// Checks a password in the same way. With nothing stored (no such account) it takes just as long and says no.
pub async fn verify_aside(password: &str, stored: Option<&str>) -> bool {
    static NOBODY: OnceLock<String> = OnceLock::new();
    let (password, stored) = (password.to_owned(), stored.map(str::to_owned));
    let Ok(_turn) = TURNS.acquire().await else { return false };
    let check = move || match stored {
        Some(stored) => verify_password(&password, &stored),
        None => {
            verify_password(&password, NOBODY.get_or_init(|| hash_password("not-a-password").unwrap_or_default()));
            false
        }
    };
    spawn_blocking(check).await.unwrap_or(false)
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

/// A new random token for a cookie or a reset link.
pub fn new_token() -> String {
    hex(&rand::random::<[u8; 32]>())
}

/// What the database keeps for a token.
pub fn token_hash(token: &str) -> String {
    token_hash_of(token.as_bytes())
}

/// SHA-256 in hex.
pub fn token_hash_of(bytes: &[u8]) -> String {
    hex(&Sha256::digest(bytes))
}

/// Unix seconds now.
pub fn now() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|elapsed| elapsed.as_secs() as i64).unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::{hash_aside, hash_password, new_token, token_hash, verify_aside, verify_password};

    #[test]
    fn passwords_verify_and_tokens_hash() {
        let hash = hash_password("correct horse").expect("hashes");
        assert!(verify_password("correct horse", &hash));
        assert!(!verify_password("wrong", &hash));
        let token = new_token();
        assert_eq!(token.len(), 64);
        assert_eq!(token_hash(&token).len(), 64);
        assert_ne!(token_hash(&token), token);
    }

    #[tokio::test]
    async fn nobody_has_no_password() {
        let hash = hash_aside("correct horse").await.expect("hashes");
        assert!(verify_aside("correct horse", Some(&hash)).await);
        assert!(!verify_aside("wrong", Some(&hash)).await);
        assert!(!verify_aside("not-a-password", None).await);
    }

    /// Written by the reference `argon2` tool with the settings accounts already use: an upgrade must never lock people out.
    #[test]
    fn a_hash_stored_before_an_upgrade_still_verifies() {
        let stored = "$argon2id$v=19$m=19456,t=2,p=1$c2l4dGVlbmJ5dGVzYWx0IQ$ZQeRKzbIiE9DD23P4knuIlf14Hu+AsUb4fbA1DN6ZNc";
        assert!(verify_password("old-pass-123", stored));
        assert!(!verify_password("old-pass-124", stored));
        assert!(!verify_password("old-pass-123", "not a hash"));
    }
}
