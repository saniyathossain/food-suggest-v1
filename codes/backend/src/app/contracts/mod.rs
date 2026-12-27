//! Interfaces. Drivers implement these; the container (AppState) holds `Arc<dyn Contract>`.
use crate::app::enums::{AppEventKind, AppGrade, AppPlatform, AppScreen};
use crate::app::exceptions::AppError;
use async_trait::async_trait;
use std::time::Duration;

/// Key/value cache store (memory, redis, null). Values are serialized strings.
#[async_trait]
pub trait CacheStore: Send + Sync {
    async fn get(&self, key: &str) -> Option<String>;
    async fn put(&self, key: &str, value: &str, ttl: Duration);
    async fn forget(&self, key: &str);
    fn driver(&self) -> &'static str;
}

/// File storage disk (local now; s3 later) — same shape as Laravel's Storage facade.
#[async_trait]
pub trait StorageDisk: Send + Sync {
    async fn put(&self, path: &str, bytes: &[u8]) -> Result<(), AppError>;
    async fn get(&self, path: &str) -> Result<Option<Vec<u8>>, AppError>;
    async fn delete(&self, path: &str) -> Result<(), AppError>;
    fn url(&self, path: &str) -> String;
    fn driver(&self) -> &'static str;
}

/// Outgoing mail (password resets): `log` sends nothing, `smtp` sends.
#[async_trait]
pub trait Mailer: Send + Sync {
    async fn send(&self, to: &str, subject: &str, body: &str) -> Result<(), AppError>;
    /// Whether a mail really leaves: pages must not promise one otherwise.
    fn delivers(&self) -> bool;
    fn driver(&self) -> &'static str;
}

/// One visit's counts on their way to another service. It holds nothing about the person: `visit` is a number made for this visit and kept nowhere.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VisitCounts {
    pub visit: String,
    pub platform: AppPlatform,
    pub lines: Vec<CountedLine>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CountedLine {
    pub name: AppEventKind,
    pub screen: Option<AppScreen>,
    pub grade: Option<AppGrade>,
    pub count: i32,
}

/// Where the counts are passed on to. New service = new implementation in providers/analytics + one match arm in `make`.
#[async_trait]
pub trait CountSink: Send + Sync {
    async fn send(&self, counts: &VisitCounts) -> Result<(), AppError>;
    /// Tries the settings (the admin's test button); a short answer for a person. Never holds a secret.
    async fn check(&self) -> Result<String, AppError>;
    /// The name of the other service, as people read it when they are asked; None = nothing leaves and nobody is asked.
    fn passes_to(&self) -> Option<&str>;
    fn driver(&self) -> &'static str;
}

/// What a checkout asks a gateway for.
pub struct CheckoutRequest {
    /// our payment id (also the invoice / tran_id at the gateway)
    pub payment_id: String,
    pub amount_bdt: i32,
    /// where the gateway sends the payer back (and SSLCommerz its IPN)
    pub return_url: String,
    pub customer_name: String,
    pub customer_email: String,
    pub product: String,
}

/// What the payer does next.
pub enum CheckoutStep {
    /// open the gateway's page; `reference` is its id for the payment (kept as gateway_ref)
    Redirect { url: String, reference: String },
    /// pay outside the app and type the transaction id (manual transfers)
    Manual,
}

/// The gateway's own answer about a payment, checked server to server (never trusted from the browser).
pub struct Verification {
    pub paid: bool,
    /// the payer cancelled (not a failure to report)
    pub cancelled: bool,
    pub gateway_ref: String,
    /// what the gateway says was paid, in whole taka; must equal the payment's amount
    pub amount_bdt: Option<i32>,
    pub detail: serde_json::Value,
}

/// A payment gateway driver. New gateway = new implementation in providers/payments + one match arm in `make`.
#[async_trait]
pub trait PaymentGateway: Send + Sync {
    async fn start(&self, request: &CheckoutRequest) -> Result<CheckoutStep, AppError>;
    /// `params` = what came back on the return URL (query or form); `reference` = the stored gateway_ref.
    async fn verify(&self, params: &std::collections::HashMap<String, String>, payment_id: &str, reference: &str) -> Result<Verification, AppError>;
    /// Try the credentials (admin "test connection"); a short human answer.
    async fn check(&self) -> Result<String, AppError>;
}
