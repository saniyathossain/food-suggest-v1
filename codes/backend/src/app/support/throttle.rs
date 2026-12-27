//! Counts tries per key in a time window, in memory (a restart forgets them). A try is counted before the work it guards, so many
//! at the same moment cannot pass the limit together. Keys are hashed: their length is fixed and no email is kept.
use crate::app::support::secrets::{now, token_hash};
use std::collections::HashMap;
use std::sync::{Mutex, PoisonError};

/// Past this many keys the finished windows are swept out, then the oldest key goes.
const MAX_KEYS: usize = 50_000;

#[derive(Default)]
pub struct Throttle {
    table: Mutex<HashMap<String, (u32, i64)>>,
}

impl Throttle {
    /// Count one try. False = the limit was already used up in this window, and nothing is counted.
    pub fn take(&self, key: &str, limit: u32, window_seconds: i64) -> bool {
        self.take_at(key, limit, window_seconds, now())
    }

    fn take_at(&self, key: &str, limit: u32, window_seconds: i64, at: i64) -> bool {
        let key = token_hash(key);
        let mut table = self.table.lock().unwrap_or_else(PoisonError::into_inner);
        if table.len() >= MAX_KEYS && !table.contains_key(&key) {
            table.retain(|_, (_, since)| at - *since < window_seconds);
            if table.len() >= MAX_KEYS {
                let oldest = table.iter().min_by_key(|(_, (_, since))| *since).map(|(key, _)| key.clone());
                oldest.and_then(|key| table.remove(&key));
            }
        }
        let entry = table.entry(key).or_insert((0, at));
        if at - entry.1 >= window_seconds {
            *entry = (0, at);
        }
        if entry.0 >= limit {
            return false;
        }
        entry.0 += 1;
        true
    }

    /// How many tries were counted for a key in the window that runs now.
    pub fn count(&self, key: &str, window_seconds: i64) -> u32 {
        let table = self.table.lock().unwrap_or_else(PoisonError::into_inner);
        table.get(&token_hash(key)).filter(|(_, since)| now() - since < window_seconds).map_or(0, |(count, _)| *count)
    }

    /// Forget a key (its owner got in).
    pub fn clear(&self, key: &str) {
        self.table.lock().unwrap_or_else(PoisonError::into_inner).remove(&token_hash(key));
    }
}

#[cfg(test)]
mod tests {
    use super::Throttle;

    #[test]
    fn a_window_holds_its_limit_and_then_starts_again() {
        let throttle = Throttle::default();
        assert!((0..5).all(|_| throttle.take_at("a", 5, 900, 100)));
        assert!(!throttle.take_at("a", 5, 900, 999));
        assert!(throttle.take_at("b", 5, 900, 999), "another key has its own count");
        assert!(throttle.take_at("a", 5, 900, 1000));
    }

    #[test]
    fn clearing_a_key_gives_its_tries_back() {
        let throttle = Throttle::default();
        assert!(throttle.take("a", 1, 900));
        assert!(!throttle.take("a", 1, 900));
        assert_eq!((throttle.count("a", 900), throttle.count("b", 900)), (1, 0));
        throttle.clear("a");
        assert!(throttle.take("a", 1, 900));
    }
}
