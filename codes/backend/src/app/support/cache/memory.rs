use crate::app::contracts::CacheStore;
use async_trait::async_trait;
use std::collections::HashMap;
use std::sync::RwLock;
use std::time::{Duration, Instant};

/// In-process cache. Fast, per container; use redis when running more than one replica.
#[derive(Default)]
pub struct MemoryCache {
    entries: RwLock<HashMap<String, (Instant, String)>>,
}

const MAX_ENTRIES: usize = 2048;

#[async_trait]
impl CacheStore for MemoryCache {
    async fn get(&self, key: &str) -> Option<String> {
        let entries = self.entries.read().ok()?;
        let (expires, value) = entries.get(key)?;
        (*expires > Instant::now()).then(|| value.clone())
    }

    async fn put(&self, key: &str, value: &str, ttl: Duration) {
        let Ok(mut entries) = self.entries.write() else { return };
        if entries.len() >= MAX_ENTRIES {
            let now = Instant::now();
            entries.retain(|_, (expires, _)| *expires > now);
            // still full: the one that runs out first makes room
            if entries.len() >= MAX_ENTRIES && !entries.contains_key(key) {
                let first = entries.iter().min_by_key(|(_, (expires, _))| *expires).map(|(key, _)| key.clone());
                first.and_then(|key| entries.remove(&key));
            }
        }
        entries.insert(key.to_owned(), (Instant::now() + ttl, value.to_owned()));
    }

    async fn forget(&self, key: &str) {
        if let Ok(mut entries) = self.entries.write() {
            entries.remove(key);
        }
    }

    fn driver(&self) -> &'static str {
        "memory"
    }
}

#[cfg(test)]
mod tests {
    use super::{MemoryCache, MAX_ENTRIES};
    use crate::app::contracts::CacheStore;
    use std::time::Duration;

    #[tokio::test]
    async fn it_never_grows_past_its_limit() {
        let cache = MemoryCache::default();
        for number in 0..MAX_ENTRIES + 50 {
            cache.put(&format!("k{number}"), "v", Duration::from_secs(60 + number as u64)).await;
        }
        assert_eq!(cache.entries.read().expect("entries").len(), MAX_ENTRIES);
        assert!(cache.get("k0").await.is_none() && cache.get(&format!("k{}", MAX_ENTRIES + 49)).await.is_some());
    }
}
