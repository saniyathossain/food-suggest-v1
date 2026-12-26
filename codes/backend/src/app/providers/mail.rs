//! Mail driver from env (MAIL_DRIVER): `log` (default) sends nothing and only notes that a mail was due; `smtp` sends it. The words of
//! a mail are never logged: a reset link in a log is a way into the account.
use crate::app::contracts::Mailer;
use crate::app::enums::{MailDriver, MailEncryption};
use crate::app::exceptions::AppError;
use crate::config::MailSection;
use async_trait::async_trait;
use lettre::message::header::ContentType;
use lettre::message::Mailbox;
use lettre::transport::smtp::authentication::Credentials;
use lettre::{AsyncSmtpTransport, AsyncTransport, Message, Tokio1Executor};
use std::sync::Arc;
use std::time::Duration;

pub struct LogMailer;

#[async_trait]
impl Mailer for LogMailer {
    async fn send(&self, to: &str, subject: &str, _body: &str) -> Result<(), AppError> {
        // the address is personal data: log only its domain
        let domain = to.split('@').nth(1).unwrap_or("?");
        tracing::info!(what = "mail.not_sent", to_domain = domain, subject);
        Ok(())
    }

    fn delivers(&self) -> bool {
        false
    }

    fn driver(&self) -> &'static str {
        "log"
    }
}

pub struct SmtpMailer {
    transport: AsyncSmtpTransport<Tokio1Executor>,
    from: Mailbox,
}

impl SmtpMailer {
    fn new(config: &MailSection) -> Result<Self, String> {
        let from = config.from.parse().map_err(|_| "MAIL_FROM must be an address, like Pathya <no-reply@example.com>".to_owned())?;
        let host = config.host.as_str();
        if host.is_empty() {
            return Err("MAIL_HOST is needed when MAIL_DRIVER=smtp".to_owned());
        }
        let builder = match config.encryption {
            MailEncryption::Tls => AsyncSmtpTransport::<Tokio1Executor>::relay(host).map_err(|error| error.to_string())?,
            MailEncryption::Starttls => AsyncSmtpTransport::<Tokio1Executor>::starttls_relay(host).map_err(|error| error.to_string())?,
            MailEncryption::None => AsyncSmtpTransport::<Tokio1Executor>::builder_dangerous(host),
        };
        let mut builder = builder.port(config.port).timeout(Some(Duration::from_secs(15)));
        if !config.username.is_empty() {
            builder = builder.credentials(Credentials::new(config.username.clone(), config.password.clone()));
        }
        Ok(Self { transport: builder.build(), from })
    }
}

#[async_trait]
impl Mailer for SmtpMailer {
    async fn send(&self, to: &str, subject: &str, body: &str) -> Result<(), AppError> {
        // errors are passed on without the address or the words of the mail
        let to: Mailbox = to.parse().map_err(|_| AppError::Internal("mail: the address cannot be used".to_owned()))?;
        let message = Message::builder()
            .from(self.from.clone())
            .to(to)
            .subject(subject)
            .header(ContentType::TEXT_PLAIN)
            .body(body.to_owned())
            .map_err(|error| AppError::Internal(format!("mail: {error}")))?;
        self.transport.send(message).await.map_err(|error| AppError::Internal(format!("mail: {error}")))?;
        Ok(())
    }

    fn delivers(&self) -> bool {
        true
    }

    fn driver(&self) -> &'static str {
        "smtp"
    }
}

pub fn make(config: &MailSection) -> Result<Arc<dyn Mailer>, String> {
    Ok(match config.driver {
        MailDriver::Smtp => Arc::new(SmtpMailer::new(config)?),
        MailDriver::Log => Arc::new(LogMailer),
    })
}
