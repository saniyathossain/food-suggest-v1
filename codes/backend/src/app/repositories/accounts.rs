//! Accounts: users, sessions, password resets, the admin user list and the audit log. Every query is bound and indexed
//! (lower(email), token hashes, tier, created_at).
use crate::app::enums::{ClientKind, Role};
use crate::app::exceptions::AppError;
use crate::app::models::{audit_entry, password_reset, session, user};
use crate::app::support::clock::today;
use crate::app::support::secrets::now;
use sea_orm::sea_query::{Expr, ExprTrait, Func};
use sea_orm::ActiveValue::{NotSet, Set};
use sea_orm::{
    ActiveModelTrait, ColumnTrait, Condition, ConnectionTrait, DatabaseConnection, DbBackend, EntityTrait, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect, SqlErr, Statement, TransactionTrait,
};
use serde_json::Value;

pub struct AccountRepository {
    db: DatabaseConnection,
}

/// Filters for the admin user list.
#[derive(Debug, Default)]
pub struct UserFilter {
    pub query: Option<String>,
    pub role: Option<Role>,
    pub tier_id: Option<i32>,
    pub page: u64,
    pub per_page: u64,
}

/// A sign-in to remember.
pub struct NewSession<'request> {
    pub user_id: i32,
    pub token_hash: String,
    pub kind: ClientKind,
    /// how long it lasts
    pub seconds: i64,
    pub agent: &'request str,
    pub device_id: Option<String>,
    pub device_name: &'request str,
}

impl AccountRepository {
    pub fn new(db: DatabaseConnection) -> Self {
        Self { db }
    }

    pub async fn by_email(&self, email: &str) -> Result<Option<user::Model>, AppError> {
        let lowered = email.trim().to_lowercase();
        Ok(user::Entity::find().filter(Expr::expr(Func::lower(Expr::col(user::Column::Email))).eq(lowered)).one(&self.db).await?)
    }

    pub async fn by_id(&self, id: i32) -> Result<Option<user::Model>, AppError> {
        Ok(user::Entity::find_by_id(id).one(&self.db).await?)
    }

    /// Super admins who can sign in now.
    pub async fn count_super_admins(&self) -> Result<u64, AppError> {
        Ok(user::Entity::find().filter(user::Column::Role.eq(Role::SuperAdmin)).filter(user::Column::Active.eq(true)).count(&self.db).await?)
    }

    /// None when the email was taken a moment earlier.
    pub async fn create(&self, email: &str, password_hash: String, name: &str, locale: &str) -> Result<Option<user::Model>, AppError> {
        let made = user::ActiveModel {
            id: NotSet,
            email: Set(email.trim().to_lowercase()),
            password_hash: Set(password_hash),
            name: Set(name.trim().to_owned()),
            role: Set(Role::User),
            tier_id: Set(None),
            tier_expires_on: Set(None),
            locale: Set(locale.to_owned()),
            active: Set(true),
        }
        .insert(&self.db)
        .await;
        match made {
            Ok(user) => Ok(Some(user)),
            Err(error) if matches!(error.sql_err(), Some(SqlErr::UniqueConstraintViolation(_))) => Ok(None),
            Err(error) => Err(error.into()),
        }
    }

    /// A phone that signs in again gets a new session in the place of its old one.
    pub async fn start_session(&self, new: NewSession<'_>) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        if let Some(device) = &new.device_id {
            session::Entity::delete_many().filter(session::Column::UserId.eq(new.user_id)).filter(session::Column::DeviceId.eq(device.as_str())).exec(&transaction).await?;
        }
        session::ActiveModel {
            token_hash: Set(new.token_hash),
            user_id: Set(new.user_id),
            expires_at: Set(now() + new.seconds),
            user_agent: Set(new.agent.chars().take(200).collect()),
            id: NotSet,
            kind: Set(new.kind),
            device_id: Set(new.device_id),
            device_name: Set(new.device_name.chars().take(80).collect()),
            last_seen_on: Set(today()),
        }
        .insert(&transaction)
        .await?;
        let stamp = Statement::from_sql_and_values(DbBackend::Postgres, "UPDATE users SET last_login_at = now() WHERE id = $1", [new.user_id.into()]);
        transaction.execute_raw(stamp).await?;
        Ok(transaction.commit().await?)
    }

    /// Who holds a token of this kind, and the session's number, if the session is live and the account active. The first use of a day is noted.
    pub async fn session_user(&self, token_hash: &str, kind: ClientKind) -> Result<Option<(user::Model, i64)>, AppError> {
        let live = session::Entity::find_by_id(token_hash.to_owned()).filter(session::Column::ExpiresAt.gt(now())).filter(session::Column::Kind.eq(kind));
        let Some(found) = live.one(&self.db).await? else { return Ok(None) };
        let day = today();
        if found.last_seen_on != day {
            session::Entity::update_many().col_expr(session::Column::LastSeenOn, Expr::value(day)).filter(session::Column::Id.eq(found.id)).exec(&self.db).await?;
        }
        let holder = user::Entity::find_by_id(found.user_id).filter(user::Column::Active.eq(true)).one(&self.db).await?;
        Ok(holder.map(|user| (user, found.id)))
    }

    /// Where an account is signed in now, last used first.
    pub async fn sessions(&self, user_id: i32) -> Result<Vec<session::Model>, AppError> {
        Ok(session::Entity::find()
            .filter(session::Column::UserId.eq(user_id))
            .filter(session::Column::ExpiresAt.gt(now()))
            .order_by_desc(session::Column::LastSeenOn)
            .order_by_desc(session::Column::Id)
            .limit(100)
            .all(&self.db)
            .await?)
    }

    /// Ends sessions of an account: the one named, or all but one. Returns how many.
    pub async fn end_sessions(&self, user_id: i32, only: Option<i64>, but: Option<i64>) -> Result<u64, AppError> {
        let mut query = session::Entity::delete_many().filter(session::Column::UserId.eq(user_id));
        if let Some(id) = only {
            query = query.filter(session::Column::Id.eq(id));
        }
        if let Some(id) = but {
            query = query.filter(session::Column::Id.ne(id));
        }
        Ok(query.exec(&self.db).await?.rows_affected)
    }

    /// Deletes an account. Profiles, conditions, medicines, lab values, meals, shares, sessions go with it (ON DELETE CASCADE); payments stay
    /// without the person, and the audit trail keeps a number in the place of the email. Returns how many payments were kept.
    pub async fn delete(&self, found: &user::Model) -> Result<u64, AppError> {
        let run = |sql: &str, values: Vec<sea_orm::Value>| Statement::from_sql_and_values(DbBackend::Postgres, sql, values);
        let transaction = self.db.begin().await?;
        let payments = transaction.execute_raw(run("UPDATE payments SET user_id = NULL, payer_ref = '', detail = '{}'::jsonb WHERE user_id = $1", vec![found.id.into()])).await?.rows_affected();
        transaction.execute_raw(run("UPDATE audit_log SET subject = 'account:' || $1::text WHERE lower(subject) = lower($2)", vec![found.id.to_string().into(), found.email.clone().into()])).await?;
        user::Entity::delete_by_id(found.id).exec(&transaction).await?;
        transaction.commit().await?;
        Ok(payments)
    }

    pub async fn end_session(&self, token_hash: &str) -> Result<(), AppError> {
        session::Entity::delete_by_id(token_hash.to_owned()).exec(&self.db).await?;
        Ok(())
    }

    pub async fn end_all_sessions(&self, user_id: i32) -> Result<(), AppError> {
        session::Entity::delete_many().filter(session::Column::UserId.eq(user_id)).exec(&self.db).await?;
        Ok(())
    }

    /// Takes away sessions and reset links that have run out. Returns how many.
    pub async fn prune(&self) -> Result<u64, AppError> {
        let sessions = session::Entity::delete_many().filter(session::Column::ExpiresAt.lte(now())).exec(&self.db).await?.rows_affected;
        let resets = password_reset::Entity::delete_many().filter(password_reset::Column::ExpiresAt.lte(now())).exec(&self.db).await?.rows_affected;
        Ok(sessions + resets)
    }

    pub async fn create_reset(&self, user_id: i32, token_hash: String, ttl_seconds: i64) -> Result<(), AppError> {
        password_reset::Entity::delete_many().filter(password_reset::Column::UserId.eq(user_id)).exec(&self.db).await?;
        password_reset::ActiveModel { token_hash: Set(token_hash), user_id: Set(user_id), expires_at: Set(now() + ttl_seconds), used: Set(false) }.insert(&self.db).await?;
        Ok(())
    }

    /// Use a reset token once: returns its user when it is live and unused.
    pub async fn consume_reset(&self, token_hash: &str) -> Result<Option<i32>, AppError> {
        let Some(found) = password_reset::Entity::find_by_id(token_hash.to_owned()).one(&self.db).await? else { return Ok(None) };
        if found.used || found.expires_at <= now() {
            return Ok(None);
        }
        let user_id = found.user_id;
        let mut active: password_reset::ActiveModel = found.into();
        active.used = Set(true);
        active.update(&self.db).await?;
        Ok(Some(user_id))
    }

    pub async fn set_password(&self, user_id: i32, password_hash: String) -> Result<(), AppError> {
        user::Entity::update_many().col_expr(user::Column::PasswordHash, Expr::value(password_hash)).filter(user::Column::Id.eq(user_id)).exec(&self.db).await?;
        Ok(())
    }

    pub async fn update(&self, user_id: i32, role: Option<Role>, tier_id: Option<Option<i32>>, active: Option<bool>) -> Result<user::Model, AppError> {
        let found = self.by_id(user_id).await?.ok_or(AppError::NotFound("user"))?;
        let mut model: user::ActiveModel = found.into();
        if let Some(role) = role {
            model.role = Set(role);
        }
        if let Some(tier) = tier_id {
            model.tier_id = Set(tier);
            // set by an admin: no end day
            model.tier_expires_on = Set(None);
        }
        if let Some(active) = active {
            model.active = Set(active);
        }
        Ok(model.update(&self.db).await?)
    }

    pub async fn set_role_by_email(&self, email: &str, role: Role) -> Result<bool, AppError> {
        let Some(found) = self.by_email(email).await? else { return Ok(false) };
        self.update(found.id, Some(role), None, None).await?;
        Ok(true)
    }

    /// One page of users (newest first) and the total, for the admin list.
    pub async fn list(&self, filter: &UserFilter) -> Result<(Vec<user::Model>, u64), AppError> {
        let mut condition = Condition::all();
        if let Some(text) = filter.query.as_deref().map(str::trim).filter(|text| !text.is_empty()) {
            let pattern = format!("%{}%", text.to_lowercase().replace('%', "").replace('_', ""));
            condition = condition.add(Condition::any().add(Expr::expr(Func::lower(Expr::col(user::Column::Email))).like(&pattern)).add(Expr::expr(Func::lower(Expr::col(user::Column::Name))).like(&pattern)));
        }
        if let Some(role) = filter.role {
            condition = condition.add(user::Column::Role.eq(role));
        }
        if let Some(tier) = filter.tier_id {
            condition = condition.add(user::Column::TierId.eq(tier));
        }
        let query = user::Entity::find().filter(condition).order_by_desc(user::Column::Id);
        let total = query.clone().count(&self.db).await?;
        let per_page = filter.per_page.clamp(1, 100);
        let rows = query.offset(filter.page * per_page).limit(per_page).all(&self.db).await?;
        Ok((rows, total))
    }

    pub async fn audit(&self, user_id: Option<i32>, action: &str, subject: &str, detail: Value) {
        let row = audit_entry::ActiveModel { id: NotSet, user_id: Set(user_id), action: Set(action.to_owned()), subject: Set(subject.chars().take(160).collect()), detail: Set(detail) };
        if let Err(error) = row.insert(&self.db).await {
            tracing::warn!(what = "audit.failed", why = %error);
        }
    }
}
