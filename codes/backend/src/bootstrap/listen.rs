//! The door: takes connections and gives each its limits. Somebody who opens a connection and says nothing, or lets the head of a request
//! drip in, is sent away; without this such connections stay for ever and fill the server up.
use axum::body::Body;
use axum::extract::{ConnectInfo, Request};
use axum::Router;
use hyper::body::Incoming;
use hyper::server::conn::http1;
use hyper_util::rt::{TokioIo, TokioTimer};
use hyper_util::server::graceful::GracefulShutdown;
use hyper_util::service::TowerToHyperService;
use std::future::Future;
use std::net::SocketAddr;
use std::sync::Arc;
use std::time::Duration;
use tokio::net::{TcpListener, TcpStream};
use tokio::sync::Semaphore;
use tower::ServiceExt;

pub struct Limits {
    /// from the opening of a connection, or its last answer, to the whole head of the next request; a little longer than a proxy in front
    /// keeps an idle connection (nginx: 60 s), so that the proxy is the one that closes it
    pub head: Duration,
    /// connections open at once; the next ones wait at the door
    pub connections: usize,
    /// for answers under way when the server is told to stop (Docker waits 10 s)
    pub goodbye: Duration,
}

impl Default for Limits {
    fn default() -> Self {
        Self { head: Duration::from_secs(65), connections: 4096, goodbye: Duration::from_secs(8) }
    }
}

/// The next connection; a failure to take one (no file handles left) waits a moment instead of spinning.
async fn next(listener: &TcpListener) -> (TcpStream, SocketAddr) {
    loop {
        match listener.accept().await {
            Ok(found) => return found,
            Err(error) => {
                tracing::warn!(what = "http.accept_failed", why = %error);
                tokio::time::sleep(Duration::from_millis(500)).await;
            }
        }
    }
}

pub async fn listen(listener: TcpListener, app: Router, limits: Limits, stop: impl Future<Output = ()>) {
    let places = Arc::new(Semaphore::new(limits.connections));
    let watcher = GracefulShutdown::new();
    let mut stop = std::pin::pin!(stop);
    loop {
        let taken = async {
            let place = places.clone().acquire_owned().await;
            (place, next(&listener).await)
        };
        let (place, (stream, peer)) = tokio::select! {
            taken = taken => taken,
            () = &mut stop => break,
        };
        let _ = stream.set_nodelay(true);
        let app = app.clone();
        let service = tower::service_fn(move |request: Request<Incoming>| {
            let mut request = request.map(Body::new);
            request.extensions_mut().insert(ConnectInfo(peer));
            app.clone().oneshot(request)
        });
        let connection = http1::Builder::new().timer(TokioTimer::new()).header_read_timeout(limits.head).serve_connection(TokioIo::new(stream), TowerToHyperService::new(service));
        let connection = watcher.watch(connection);
        tokio::spawn(async move {
            // a reader who went away, or was sent away, is no error of ours
            let _ = connection.await;
            drop(place);
        });
    }
    drop(listener);
    let _ = tokio::time::timeout(limits.goodbye, watcher.shutdown()).await;
}

#[cfg(test)]
mod tests {
    use super::{listen, Limits};
    use axum::extract::ConnectInfo;
    use axum::routing::get;
    use axum::Router;
    use std::net::SocketAddr;
    use std::time::Duration;
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    use tokio::net::{TcpListener, TcpStream};
    use tokio::sync::oneshot;
    use tokio::time::timeout;

    const SOON: Duration = Duration::from_secs(3);

    async fn open(connections: usize) -> (SocketAddr, oneshot::Sender<()>) {
        let listener = TcpListener::bind("127.0.0.1:0").await.expect("port");
        let address = listener.local_addr().expect("address");
        let app = Router::new()
            .route("/", get(|ConnectInfo(peer): ConnectInfo<SocketAddr>| async move { format!("hello {}", peer.ip()) }))
            .route("/long", get(|| async { tokio::time::sleep(Duration::from_millis(400)).await; "done" }));
        let (stop, stopped) = oneshot::channel();
        let limits = Limits { head: Duration::from_millis(200), connections, goodbye: SOON };
        tokio::spawn(listen(listener, app, limits, async { let _ = stopped.await; }));
        (address, stop)
    }

    async fn said(stream: &mut TcpStream) -> String {
        let mut text = String::new();
        timeout(SOON, stream.read_to_string(&mut text)).await.expect("the server closes it").ok();
        text
    }

    #[tokio::test]
    async fn an_answer_knows_who_asked() {
        let (address, _stop) = open(9).await;
        let mut stream = TcpStream::connect(address).await.expect("connection");
        stream.write_all(b"GET / HTTP/1.1\r\nhost: a\r\nconnection: close\r\n\r\n").await.expect("sent");
        assert!(said(&mut stream).await.ends_with("hello 127.0.0.1"));
    }

    #[tokio::test]
    async fn silence_half_a_head_and_an_idle_line_are_closed() {
        let (address, _stop) = open(9).await;
        for sent in [&b""[..], b"GET / HTTP/1.1\r\nhost: a\r\nx-", b"GET / HTTP/1.1\r\nhost: a\r\n\r\n"] {
            let mut stream = TcpStream::connect(address).await.expect("connection");
            stream.write_all(sent).await.expect("sent");
            said(&mut stream).await;
        }
    }

    #[tokio::test]
    async fn a_full_house_opens_again() {
        let (address, _stop) = open(1).await;
        let _silent = TcpStream::connect(address).await.expect("connection");
        let mut stream = TcpStream::connect(address).await.expect("connection");
        stream.write_all(b"GET / HTTP/1.1\r\nhost: a\r\nconnection: close\r\n\r\n").await.expect("sent");
        assert!(said(&mut stream).await.contains("hello"));
    }

    #[tokio::test]
    async fn an_answer_under_way_is_finished_before_the_server_stops() {
        let (address, stop) = open(9).await;
        let mut stream = TcpStream::connect(address).await.expect("connection");
        stream.write_all(b"GET /long HTTP/1.1\r\nhost: a\r\n\r\n").await.expect("sent");
        tokio::time::sleep(Duration::from_millis(100)).await;
        stop.send(()).expect("running");
        assert!(said(&mut stream).await.ends_with("done"));
    }
}
