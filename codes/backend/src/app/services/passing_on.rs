//! Hands counts to the other service in the background: whoever sent them never waits, sees no error of it and is never slower for it. The queue
//! is short and lives in memory; when it is full, or the other side does not answer, counts are dropped and only that is noted.
use crate::app::contracts::{CountSink, VisitCounts};
use crate::app::dtos::app::PassingOnDto;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::mpsc::{channel, Receiver, Sender};
use tokio::time::Instant;

const MOST_WAITING: usize = 500;
/// After so many failures in a row the other side is left alone for a while.
const MOST_FAILURES: u32 = 3;
const PAUSE: Duration = Duration::from_secs(300);

#[derive(Default)]
struct Tally {
    sent: AtomicU64,
    failed: AtomicU64,
    dropped: AtomicU64,
}

pub struct PassingOn {
    sink: Arc<dyn CountSink>,
    queue: Sender<VisitCounts>,
    tally: Arc<Tally>,
}

async fn work(sink: Arc<dyn CountSink>, mut queue: Receiver<VisitCounts>, tally: Arc<Tally>, pause: Duration) {
    let mut failures = 0;
    let mut closed_until: Option<Instant> = None;
    while let Some(counts) = queue.recv().await {
        if closed_until.is_some_and(|until| Instant::now() < until) {
            tally.dropped.fetch_add(1, Ordering::Relaxed);
            continue;
        }
        closed_until = None;
        match sink.send(&counts).await {
            Ok(()) => {
                failures = 0;
                tally.sent.fetch_add(1, Ordering::Relaxed);
            }
            Err(error) => {
                failures += 1;
                tally.failed.fetch_add(1, Ordering::Relaxed);
                if failures >= MOST_FAILURES {
                    tracing::warn!(what = "analytics.paused", seconds = pause.as_secs(), why = %error);
                    closed_until = Some(Instant::now() + pause);
                    failures = 0;
                }
            }
        }
    }
}

impl PassingOn {
    pub fn start(sink: Arc<dyn CountSink>) -> Self {
        Self::with_pause(sink, PAUSE)
    }

    fn with_pause(sink: Arc<dyn CountSink>, pause: Duration) -> Self {
        let (queue, waiting) = channel(MOST_WAITING);
        let tally = Arc::new(Tally::default());
        if sink.passes_to().is_some() {
            tokio::spawn(work(sink.clone(), waiting, tally.clone(), pause));
        }
        Self { sink, queue, tally }
    }

    /// The other service's name; None = nothing is passed on.
    pub fn service(&self) -> Option<String> {
        self.sink.passes_to().map(str::to_owned)
    }

    pub fn is_on(&self) -> bool {
        self.sink.passes_to().is_some()
    }

    /// Never waits and never fails.
    pub fn take(&self, counts: VisitCounts) {
        if self.is_on() && self.queue.try_send(counts).is_err() {
            self.tally.dropped.fetch_add(1, Ordering::Relaxed);
        }
    }

    pub async fn check(&self) -> Result<String, String> {
        self.sink.check().await.map_err(|error| error.to_string())
    }

    pub fn told(&self) -> PassingOnDto {
        let of = |count: &AtomicU64| count.load(Ordering::Relaxed);
        PassingOnDto { driver: self.sink.driver().to_owned(), is_on: self.is_on(), sent: of(&self.tally.sent), failed: of(&self.tally.failed), dropped: of(&self.tally.dropped) }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::app::enums::AppPlatform;
    use crate::app::exceptions::AppError;
    use async_trait::async_trait;

    struct Trial {
        is_good: bool,
        asked: AtomicU64,
    }

    #[async_trait]
    impl CountSink for Trial {
        async fn send(&self, _counts: &VisitCounts) -> Result<(), AppError> {
            self.asked.fetch_add(1, Ordering::Relaxed);
            if self.is_good { Ok(()) } else { Err(AppError::Internal("gone".to_owned())) }
        }
        async fn check(&self) -> Result<String, AppError> {
            Ok(String::new())
        }
        fn passes_to(&self) -> Option<&str> {
            Some("a test")
        }
        fn driver(&self) -> &'static str {
            "trial"
        }
    }

    fn counts() -> VisitCounts {
        VisitCounts { visit: "v".to_owned(), platform: AppPlatform::Web, lines: Vec::new() }
    }

    async fn after(is_good: bool, sendings: usize) -> (u64, PassingOnDto) {
        let sink = Arc::new(Trial { is_good, asked: AtomicU64::new(0) });
        let passing = PassingOn::start(sink.clone());
        (0..sendings).for_each(|_| passing.take(counts()));
        tokio::time::sleep(Duration::from_millis(50)).await;
        (sink.asked.load(Ordering::Relaxed), passing.told())
    }

    #[tokio::test]
    async fn what_is_given_is_sent() {
        let (asked, told) = after(true, 5).await;
        assert_eq!((asked, told.sent, told.dropped), (5, 5, 0));
    }

    #[tokio::test]
    async fn a_side_that_does_not_answer_is_left_alone_and_the_rest_is_dropped() {
        let (asked, told) = after(false, 10).await;
        assert_eq!((asked, told.failed, told.dropped), (3, 3, 7));
    }

    #[tokio::test]
    async fn a_full_queue_drops_and_does_not_wait() {
        let (_, told) = after(true, MOST_WAITING + 40).await;
        assert_eq!(told.dropped, 40);
    }
}
