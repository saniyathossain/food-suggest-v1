//! A search word that finds nothing as typed is read again as a misspelling: "brocolli" finds broccoli, "ব্রোকলি" finds ব্রকলি.
use serde_json::Value;

/// How many wrong letters a word may have: none when it is short, for then nearly every short word is near it.
fn allowed(letters: usize) -> usize {
    match letters {
        0..=3 => 0,
        4..=5 => 1,
        _ => 2,
    }
}

/// Letters to add, drop, change or swap with the next one, to make one word out of the other.
fn distance(one: &[char], other: &[char]) -> usize {
    let mut before: Vec<usize> = Vec::new();
    let mut last: Vec<usize> = (0..=other.len()).collect();
    for (row, letter) in one.iter().enumerate() {
        let mut now = vec![row + 1];
        for (column, against) in other.iter().enumerate() {
            let changed = last[column] + usize::from(letter != against);
            let mut least = changed.min(last[column + 1] + 1).min(now[column] + 1);
            if row > 0 && column > 0 && *letter == other[column - 1] && one[row - 1] == *against {
                least = least.min(before[column - 1] + 1);
            }
            now.push(least);
        }
        before = std::mem::replace(&mut last, now);
    }
    last[other.len()]
}

/// The words of a text. Bangla vowel signs belong to their word, so it is cut at spaces and punctuation, not at "not a letter".
fn words(text: &str) -> Vec<Vec<char>> {
    text.to_lowercase()
        .split(|letter: char| letter.is_whitespace() || letter.is_ascii_punctuation())
        .filter(|word| !word.is_empty())
        .map(|word| word.chars().collect())
        .collect()
}

/// Whether a word of the name, in either language, begins with the typed text.
pub fn begins(name: &Value, typed: &str) -> bool {
    ["en", "bn"].iter().filter_map(|code| name.get(code).and_then(Value::as_str)).any(|text| {
        let text = text.to_lowercase();
        text.match_indices(typed).any(|(at, _)| text[..at].chars().next_back().is_none_or(|letter| letter.is_whitespace() || letter.is_ascii_punctuation()))
    })
}

/// How far the typed words are from a name in either language; None when one of them is near no word of it.
fn misspelled(name: &Value, typed: &[Vec<char>]) -> Option<usize> {
    let known: Vec<Vec<char>> = ["en", "bn"].iter().filter_map(|code| name.get(code).and_then(Value::as_str)).flat_map(words).collect();
    typed.iter().try_fold(0, |sum, word| {
        let most = allowed(word.len());
        let nearest = known.iter().filter(|other| other.len().abs_diff(word.len()) <= most).map(|other| distance(word, other)).min()?;
        (nearest <= most).then_some(sum + nearest)
    })
}

/// The rows whose name is the nearest to the typed words, all of them when several are equally near.
pub fn nearest<'a, Row>(rows: impl Iterator<Item = &'a Row>, name: impl Fn(&Row) -> &Value, typed: &str) -> Vec<&'a Row> {
    let typed = words(typed);
    if typed.is_empty() {
        return Vec::new();
    }
    let found: Vec<(usize, &Row)> = rows.filter_map(|row| misspelled(name(row), &typed).map(|far| (far, row))).collect();
    let Some(least) = found.iter().map(|(far, _)| *far).min() else { return Vec::new() };
    found.into_iter().filter(|(far, _)| *far == least).map(|(_, row)| row).collect()
}

#[cfg(test)]
mod tests {
    use super::{begins, nearest};
    use serde_json::{json, Value};

    fn found(typed: &str) -> Vec<String> {
        let names = [
            json!({ "en": "Broccoli", "bn": "ব্রকলি" }),
            json!({ "en": "Cauliflower (phulkopi)", "bn": "ফুলকপি" }),
            json!({ "en": "Taro leaves (kochu shak)", "bn": "কচু শাক" }),
            json!({ "en": "Egg", "bn": "ডিম" }),
        ];
        nearest(names.iter(), |name: &Value| name, typed).iter().map(|name| name["en"].as_str().unwrap_or_default().to_owned()).collect()
    }

    #[test]
    fn misspelled_words_find_their_food() {
        assert_eq!(found("brocolli"), ["Broccoli"]);
        assert_eq!(found("borccoli"), ["Broccoli"]);
        assert_eq!(found("ব্রোকলি"), ["Broccoli"]);
        assert_eq!(found("fulkopi"), ["Cauliflower (phulkopi)"]);
        assert_eq!(found("kachu shaak"), ["Taro leaves (kochu shak)"]);
    }

    #[test]
    fn a_name_that_begins_so_is_told_from_one_that_holds_it() {
        assert!(begins(&json!({ "en": "Hog plum (amra)", "bn": "আমড়া" }), "amra"));
        assert!(!begins(&json!({ "en": "Star fruit (kamranga)", "bn": "কামরাঙা" }), "amra"));
        assert!(begins(&json!({ "en": "Striped snakehead (shol)", "bn": "শোল মাছ" }), "শোল"));
    }

    #[test]
    fn other_words_find_nothing() {
        assert!(found("chocolate").is_empty());
        assert!(found("eg").is_empty());
        assert!(found("abc").is_empty());
        assert!(found("  ").is_empty());
        assert!(found("broccoli pizza").is_empty());
    }
}
