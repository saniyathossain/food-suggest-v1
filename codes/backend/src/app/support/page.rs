//! What an admin list may ask for: `?per_page=` between 10 and 100, 25 by default, and `?page=` up to a number no list reaches.
const LAST: u64 = 1_000_000;

/// The page asked for, the first by default. A made-up giant one would overflow the row it starts at.
pub fn page(asked: Option<u64>) -> u64 {
    asked.unwrap_or(0).min(LAST)
}

pub fn per_page(asked: Option<u64>) -> u64 {
    asked.unwrap_or(25).clamp(10, 100)
}

#[cfg(test)]
mod tests {
    use super::{page, per_page};

    #[test]
    fn giant_page_fits_the_database() {
        assert_eq!(page(None), 0);
        assert_eq!(page(Some(7)), 7);
        assert!(i64::try_from(page(Some(u64::MAX)) * per_page(Some(u64::MAX))).is_ok());
    }

    #[test]
    fn size_is_clamped() {
        assert_eq!(per_page(None), 25);
        assert_eq!(per_page(Some(1)), 10);
        assert_eq!(per_page(Some(50)), 50);
        assert_eq!(per_page(Some(5000)), 100);
    }
}
