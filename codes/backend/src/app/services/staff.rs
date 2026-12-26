//! Who may change whose account. An admin looks after members and editors; only a super admin changes an admin or a super
//! admin. Nobody switches off their own account, and the last working super admin always stays.
use crate::app::enums::Role;
use crate::app::exceptions::AppError;
use crate::app::models::user;

/// What is being asked of an account.
#[derive(Debug, Clone, Copy)]
pub struct AccountChange {
    pub role: Option<Role>,
    pub active: Option<bool>,
}

/// `super_admins` = how many super admins can sign in now, the target included when it is one.
pub fn may_change(actor_id: Option<i32>, actor_role: Role, target: &user::Model, change: AccountChange, super_admins: u64) -> Result<(), AppError> {
    let is_self = actor_id == Some(target.id);
    if !is_self && matches!(target.role, Role::Admin | Role::SuperAdmin) && actor_role != Role::SuperAdmin {
        return Err(AppError::Forbidden);
    }
    if is_self && change.active == Some(false) {
        return Err(AppError::field("active", "you cannot switch off your own account"));
    }
    let leaves = change.active == Some(false) || change.role.is_some_and(|role| role != Role::SuperAdmin);
    if target.role == Role::SuperAdmin && target.active && leaves && super_admins <= 1 {
        return Err(AppError::field("active", "the last super admin has to stay"));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{may_change, AccountChange};
    use crate::app::enums::Role;
    use crate::app::models::user;

    fn account(id: i32, role: Role) -> user::Model {
        user::Model { id, email: "a@b.co".to_owned(), password_hash: String::new(), name: "A".to_owned(), role, tier_id: None, tier_expires_on: None, locale: "en".to_owned(), active: true }
    }

    const OFF: AccountChange = AccountChange { role: None, active: Some(false) };

    #[test]
    fn an_admin_manages_members_and_editors_only() {
        assert!(may_change(Some(1), Role::Admin, &account(2, Role::User), OFF, 1).is_ok());
        assert!(may_change(Some(1), Role::Admin, &account(2, Role::Editor), OFF, 1).is_ok());
        assert!(may_change(Some(1), Role::Admin, &account(2, Role::Admin), OFF, 1).is_err());
        assert!(may_change(Some(1), Role::Admin, &account(2, Role::SuperAdmin), OFF, 2).is_err());
    }

    #[test]
    fn nobody_switches_off_their_own_account() {
        assert!(may_change(Some(1), Role::SuperAdmin, &account(1, Role::SuperAdmin), OFF, 2).is_err());
        assert!(may_change(Some(1), Role::Admin, &account(1, Role::Admin), OFF, 1).is_err());
    }

    #[test]
    fn the_last_super_admin_stays() {
        let demote = AccountChange { role: Some(Role::User), active: None };
        let owner = account(2, Role::SuperAdmin);
        // the ADMIN_TOKEN acts as a super admin without an account
        assert!(may_change(None, Role::SuperAdmin, &owner, OFF, 1).is_err());
        assert!(may_change(None, Role::SuperAdmin, &owner, demote, 1).is_err());
        assert!(may_change(Some(1), Role::SuperAdmin, &owner, OFF, 2).is_ok());
    }
}
