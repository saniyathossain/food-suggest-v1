//! One big value, ready in memory and shared by every request instead of being read out of its text again each time. The cache store keeps
//! only a stamp: while it stands, the value is good; whoever writes takes the stamp away, on every replica at once.
use crate::app::contracts::CacheStore;
use crate::app::exceptions::AppError;
use std::future::Future;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, PoisonError, RwLock};
use std::time::{Duration, Instant};
use tokio::sync::Mutex;

/// How long the value is still good when the store has no stamp: a store that is down must not send every request to the database.
const WITHOUT_STAMP: Duration = Duration::from_secs(5);

struct Kept<Value> {
    value: Arc<Value>,
    stamp: String,
    read_at: Instant,
}

pub struct Held<Value> {
    store: Arc<dyn CacheStore>,
    key: &'static str,
    ttl: Duration,
    kept: RwLock<Option<Kept<Value>>>,
    /// one reader loads, the others wait for what it brings
    loading: Mutex<()>,
    /// goes up with every write: what was being read meanwhile is already old
    writes: AtomicU64,
}

impl<Value> Held<Value> {
    pub fn new(store: Arc<dyn CacheStore>, key: &'static str, ttl: Duration) -> Self {
        Self { store, key, ttl, kept: RwLock::new(None), loading: Mutex::new(()), writes: AtomicU64::new(0) }
    }

    fn good(&self, stamp: Option<&str>) -> Option<Arc<Value>> {
        let kept = self.kept.read().unwrap_or_else(PoisonError::into_inner);
        let kept = kept.as_ref()?;
        let is_good = match stamp {
            Some(stamp) => kept.stamp == stamp,
            None => self.store.driver() != "null" && kept.read_at.elapsed() < WITHOUT_STAMP,
        };
        is_good.then(|| kept.value.clone())
    }

    /// The value, loaded when there is none or somebody has written since. Errors are never kept.
    pub async fn get<Loader, Pending>(&self, load: Loader) -> Result<Arc<Value>, AppError>
    where
        Loader: FnOnce() -> Pending,
        Pending: Future<Output = Result<Value, AppError>>,
    {
        if let Some(value) = self.good(self.store.get(self.key).await.as_deref()) {
            return Ok(value);
        }
        let _alone = self.loading.lock().await;
        let mut stamp = self.store.get(self.key).await;
        if let Some(value) = self.good(stamp.as_deref()) {
            return Ok(value);
        }
        let writes = self.writes.load(Ordering::SeqCst);
        let stamp = match stamp.take() {
            Some(stamp) => stamp,
            None => {
                // before the reading starts, so a write during it takes this very stamp away
                let stamp = uuid::Uuid::new_v4().to_string();
                self.store.put(self.key, &stamp, self.ttl).await;
                stamp
            }
        };
        let value = Arc::new(load().await?);
        if self.writes.load(Ordering::SeqCst) == writes {
            *self.kept.write().unwrap_or_else(PoisonError::into_inner) = Some(Kept { value: value.clone(), stamp, read_at: Instant::now() });
        }
        Ok(value)
    }

    /// Call after every write, once it is committed.
    pub async fn forget(&self) {
        self.writes.fetch_add(1, Ordering::SeqCst);
        *self.kept.write().unwrap_or_else(PoisonError::into_inner) = None;
        self.store.forget(self.key).await;
    }
}

#[cfg(test)]
mod tests {
    use super::Held;
    use crate::app::support::cache::{MemoryCache, NullCache};
    use std::sync::atomic::{AtomicU32, Ordering};
    use std::sync::Arc;
    use std::time::Duration;

    const HOUR: Duration = Duration::from_secs(3600);

    #[tokio::test]
    async fn many_readers_at_once_load_once_and_share_it() {
        let held = Held::new(Arc::new(MemoryCache::default()), "k", HOUR);
        let loads = AtomicU32::new(0);
        let read = || {
            held.get(|| async {
                loads.fetch_add(1, Ordering::SeqCst);
                tokio::task::yield_now().await;
                Ok("rice".to_owned())
            })
        };
        let (one, two, three) = tokio::join!(read(), read(), read());
        let one = one.expect("value");
        assert!(Arc::ptr_eq(&one, &two.expect("value")) && Arc::ptr_eq(&one, &three.expect("value")));
        assert_eq!(loads.load(Ordering::SeqCst), 1);
    }

    #[tokio::test]
    async fn what_was_read_before_a_write_is_not_kept_after_it() {
        let held = Held::new(Arc::new(MemoryCache::default()), "k", HOUR);
        let early = held.get(|| async {
            // an admin saves while the old rows are on their way
            held.forget().await;
            Ok("old")
        });
        assert_eq!(*early.await.expect("value"), "old");
        assert_eq!(*held.get(|| async { Ok("new") }).await.expect("value"), "new");
    }

    #[tokio::test]
    async fn a_write_on_another_replica_is_seen() {
        let store = Arc::new(MemoryCache::default());
        let (here, there) = (Held::new(store.clone(), "k", HOUR), Held::new(store, "k", HOUR));
        assert_eq!(*here.get(|| async { Ok("old") }).await.expect("value"), "old");
        assert_eq!(*there.get(|| async { Ok("old") }).await.expect("value"), "old");
        there.forget().await;
        assert_eq!(*there.get(|| async { Ok("new") }).await.expect("value"), "new");
        assert_eq!(*here.get(|| async { Ok("new") }).await.expect("value"), "new");
    }

    #[tokio::test]
    async fn no_cache_means_no_cache() {
        let held = Held::new(Arc::new(NullCache), "k", HOUR);
        assert_eq!(*held.get(|| async { Ok(1) }).await.expect("value"), 1);
        assert_eq!(*held.get(|| async { Ok(2) }).await.expect("value"), 2);
    }
}
