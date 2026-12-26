//! How many wrong passwords a sign-in may cost, without letting a stranger lock somebody out. A device that signed in to this
//! account before carries a sealed cookie and has its own count, so guesses made elsewhere never touch it. Any other device is
//! counted by address and email together, with a wider limit per email against guesses spread over many addresses.
use crate::app::support::throttle::Throttle;
use crate::app::support::vault::{self, SecretKey};

pub const WINDOW_SECONDS: i64 = 15 * 60;
const TRIES: u32 = 5;
const TRIES_PER_EMAIL: u32 = 50;
/// Keeps a device's seal apart from every other value APP_KEY seals.
const PURPOSE: &str = "known-device:";

/// What a device keeps after a good sign-in; None without APP_KEY (every device then counts as new).
pub fn device_seal(key: Option<SecretKey>, user_id: i32) -> Option<String> {
    vault::seal(&key?.0, &format!("{PURPOSE}{user_id}"))
}

fn is_known(key: Option<SecretKey>, seal: Option<&str>, user_id: Option<i32>) -> bool {
    let (Some(key), Some(seal), Some(user_id)) = (key, seal, user_id) else { return false };
    vault::open(&key.0, seal).is_some_and(|plain| plain == format!("{PURPOSE}{user_id}"))
}

/// The count a sign-in belongs to.
pub struct SignInTry<'request> {
    pub email: &'request str,
    pub address: &'request str,
    pub seal: Option<&'request str>,
    /// the account behind the email, when there is one
    pub user_id: Option<i32>,
}

impl SignInTry<'_> {
    fn own_key(&self, key: Option<SecretKey>) -> (String, bool) {
        if is_known(key, self.seal, self.user_id) {
            return (format!("device/{}", self.seal.unwrap_or_default()), true);
        }
        (format!("address/{}/{}", self.address, self.email), false)
    }

    /// Count this try; false = no tries left for now.
    pub fn take(&self, throttle: &Throttle, key: Option<SecretKey>) -> bool {
        let (own, known) = self.own_key(key);
        throttle.take(&own, TRIES, WINDOW_SECONDS) && (known || throttle.take(&format!("email/{}", self.email), TRIES_PER_EMAIL, WINDOW_SECONDS))
    }

    /// The password was right: this device's count starts again.
    pub fn clear(&self, throttle: &Throttle, key: Option<SecretKey>) {
        throttle.clear(&self.own_key(key).0);
    }
}

#[cfg(test)]
mod tests {
    use super::{device_seal, SignInTry};
    use crate::app::support::throttle::Throttle;
    use crate::app::support::vault::SecretKey;

    const KEY: Option<SecretKey> = Some(SecretKey([7; 32]));

    fn from<'request>(address: &'request str, seal: Option<&'request str>) -> SignInTry<'request> {
        SignInTry { email: "a@b.co", address, seal, user_id: Some(4) }
    }

    #[test]
    fn a_stranger_cannot_lock_out_a_known_device() {
        let throttle = Throttle::default();
        let seal = device_seal(KEY, 4).expect("seals");
        assert!((0..5).all(|_| from("1.1.1.1", None).take(&throttle, KEY)));
        assert!(!from("1.1.1.1", None).take(&throttle, KEY));
        assert!(from("1.1.1.1", Some(&seal)).take(&throttle, KEY), "same address, known device");
        assert!(from("2.2.2.2", None).take(&throttle, KEY), "another address");
    }

    #[test]
    fn a_seal_of_another_account_or_a_made_up_one_counts_as_new() {
        let throttle = Throttle::default();
        let other = device_seal(KEY, 9).expect("seals");
        assert!((0..5).all(|_| from("1.1.1.1", None).take(&throttle, KEY)));
        assert!(!from("1.1.1.1", Some(&other)).take(&throttle, KEY));
        assert!(!from("1.1.1.1", Some("v1:00:00")).take(&throttle, KEY));
        assert!(device_seal(None, 4).is_none());
    }

    #[test]
    fn a_known_device_has_a_limit_too_and_many_addresses_share_one() {
        let throttle = Throttle::default();
        let seal = device_seal(KEY, 4).expect("seals");
        assert!((0..5).all(|_| from("1.1.1.1", Some(&seal)).take(&throttle, KEY)));
        assert!(!from("1.1.1.1", Some(&seal)).take(&throttle, KEY));
        let addresses: Vec<String> = (0..60).map(|number| format!("10.0.0.{number}")).collect();
        assert_eq!(addresses.iter().filter(|address| from(address, None).take(&throttle, KEY)).count(), 50);
    }
}
