//! What the server refuses, in the reader's language. Handlers write a refusal once, in English (`AppError::field("name", "enter a name")`);
//! the reader's language is known for the length of the request (`speaking`), and the answer looks the sentence up here. A sentence that is not
//! listed (the admin's own forms) stays in English. Used by exceptions/mod.rs.
use crate::app::enums::Locale;
use std::borrow::Cow;
use std::future::Future;

tokio::task_local! {
    static READER: Locale;
}

/// Runs a request with its reader's language known.
pub async fn speaking<Answer>(locale: Locale, request: impl Future<Output = Answer>) -> Answer {
    READER.scope(locale, request).await
}

/// The sentence for the reader of this request.
pub fn told(english: &str) -> Cow<'_, str> {
    in_language(english, READER.try_with(|locale| *locale).unwrap_or_default())
}

fn in_language(english: &str, locale: Locale) -> Cow<'_, str> {
    let bangla = (locale == Locale::Bn).then(|| BANGLA.iter().find(|(known, _)| *known == english)).flatten();
    bangla.map_or(Cow::Borrowed(english), |(_, words)| Cow::Borrowed(*words))
}

/// Refusals a reader or a member can meet.
const BANGLA: &[(&str, &str)] = &[
    // whole answers
    ("unauthorized", "আগে সাইন ইন করুন"),
    ("forbidden", "আপনার অ্যাকাউন্ট থেকে এটা করা যায় না"),
    ("too many attempts", "অনেকবার চেষ্টা হয়েছে; একটু পরে আবার করুন"),
    ("this is too long to send at once", "লেখাটি একবারে পাঠানোর জন্য বেশি বড়"),
    ("the sending took too long; try again", "পাঠাতে অনেক সময় লেগেছে; আবার চেষ্টা করুন"),
    ("email is not set up yet", "এখনো ইমেইল পাঠানোর ব্যবস্থা চালু হয়নি"),
    ("validation failed", "কিছু তথ্য ঠিক নেই"),
    ("Something went wrong on our side. Try again in a moment.", "আমাদের দিকে একটা সমস্যা হয়েছে। একটু পরে আবার চেষ্টা করুন।"),
    ("not found", "খুঁজে পাওয়া যায়নি"),
    ("this is not part of your plan", "এটি আপনার প্ল্যানে নেই"),
    // account
    ("email or password is not right", "ইমেইল বা পাসওয়ার্ড ঠিক নেই"),
    ("this link has expired; ask for a new one", "লিংকটির মেয়াদ শেষ; নতুন একটি চেয়ে নিন"),
    ("use 8 to 128 characters", "৮ থেকে ১২৮ অক্ষরের মধ্যে দিন"),
    ("enter a valid email", "সঠিক ইমেইল লিখুন"),
    ("enter your name", "আপনার নাম লিখুন"),
    ("an account with this email exists; sign in instead", "এই ইমেইলে অ্যাকাউন্ট আছে; সাইন ইন করুন"),
    ("no account with that email: ask them to register first", "এই ইমেইলে কোনো অ্যাকাউন্ট নেই; আগে তাঁকে অ্যাকাউন্ট খুলতে বলুন"),
    ("that is your own account", "এটা আপনার নিজের অ্যাকাউন্ট"),
    ("a profile can be shared with up to 5 accounts", "একটি প্রোফাইল সর্বোচ্চ ৫টি অ্যাকাউন্টের সঙ্গে শেয়ার করা যায়"),
    ("the password is not right", "পাসওয়ার্ড ঠিক নেই"),
    ("you are the only super admin: give somebody else that role first", "আপনিই একমাত্র সুপার অ্যাডমিন; আগে অন্য কাউকে এই দায়িত্ব দিন"),
    // the phone app
    ("write a version as 1.2.3", "সংস্করণ এভাবে লিখুন: 1.2.3"),
    ("the oldest allowed version cannot be newer than the latest", "সবচেয়ে পুরোনো সংস্করণ সর্বশেষটির চেয়ে নতুন হতে পারে না"),
    ("an https link to apps.apple.com", "apps.apple.com-এর https লিংক দিন"),
    ("an https link to play.google.com", "play.google.com-এর https লিংক দিন"),
    ("an https link", "https লিংক দিন"),
    ("at most 200 characters", "সর্বোচ্চ ২০০ অক্ষর"),
    ("write the notice in both languages, or in none", "নোটিশ দুই ভাষাতেই লিখুন, নয়তো একটিতেও নয়"),
    // the person's details
    ("enter a name", "একটি নাম লিখুন"),
    ("enter a year of birth", "জন্মের সাল লিখুন"),
    ("unknown condition", "এই রোগটি তালিকায় নেই"),
    ("enter the year it was diagnosed", "যে বছর ধরা পড়েছে সেটি লিখুন"),
    ("enter the height in centimetres (50 to 250)", "উচ্চতা সেন্টিমিটারে লিখুন (৫০ থেকে ২৫০)"),
    ("enter the waist in centimetres (30 to 250)", "কোমরের মাপ সেন্টিমিটারে লিখুন (৩০ থেকে ২৫০)"),
    ("enter the hours slept (0 to 24)", "কত ঘণ্টা ঘুমান লিখুন (০ থেকে ২৪)"),
    ("unknown place", "এই জায়গাটি তালিকায় নেই"),
    // readings and medicines
    ("enter the date (YYYY-MM-DD)", "তারিখ দিন"),
    ("enter the value", "মাপটি লিখুন"),
    ("unknown medicine", "এই ওষুধটি তালিকায় নেই"),
    ("pick a medicine or type its name", "তালিকা থেকে ওষুধ বেছে নিন, বা নাম লিখুন"),
    // meals
    ("enter a day from 2020 up to today (YYYY-MM-DD)", "২০২০ থেকে আজ পর্যন্ত কোনো দিন দিন"),
    ("enter a day (YYYY-MM-DD)", "একটি দিন দিন"),
    ("enter the grams eaten (1 to 3000)", "কত গ্রাম খেয়েছেন লিখুন (১ থেকে ৩০০০)"),
    ("unknown food", "এই খাবারটি তালিকায় নেই"),
    ("unknown way of cooking for this food", "এই খাবারের এমন রান্না তালিকায় নেই"),
    ("at most 80 letters", "সর্বোচ্চ ৮০টি অক্ষর"),
    ("1 to 80 letters", "১ থেকে ৮০টি অক্ষর লিখুন"),
    ("at most 2000 letters", "সর্বোচ্চ ২০০০টি অক্ষর"),
    ("a quarter of a serving to ten", "সিকি পরিমাণ থেকে ১০ জনের পরিমাণ পর্যন্ত"),
    ("this one cannot be counted", "এই রান্নার হিসাব করা যায় না"),
    ("a recipe, or what went in", "একটি রেসিপি বা কী কী দেওয়া হয়েছে, তা দিন"),
    ("1 to 2000", "১ থেকে ২০০০"),
    ("unknown recipe", "এই রেসিপিটি পাওয়া যায়নি"),
    ("that day is full: remove an entry first", "দিনটির খাতা ভরে গেছে; আগে একটি খাবার মুছুন"),
    // the plan
    ("between 1 and 120", "বয়স ১ থেকে ১২০-এর মধ্যে দিন"),
    ("not supported yet", "এখনো এই দেশের জন্য প্ল্যান নেই"),
    ("choose at most 6", "সর্বোচ্চ ৬টি বেছে নিন"),
    ("within three years of today", "আজ থেকে তিন বছরের মধ্যে কোনো দিন দিন"),
    ("not a method for this place", "এই জায়গার জন্য হিসাবের এই পদ্ধতি নেই"),
    // the treat day
    ("not in your plan", "আপনার প্ল্যানে এটি নেই"),
    ("not one of the favourites", "এই খাবারটি পছন্দের তালিকায় নেই"),
    ("the treat day is off", "পছন্দের দিন এখন বন্ধ আছে"),
    ("within three days of the usual day", "নিয়মিত দিনের আগে-পরে তিন দিনের মধ্যে দিন"),
    ("for adults: 18 or older", "এটি ১৮ বছর বা তার বেশি বয়সীদের জন্য"),
    ("ask your doctor first", "আগে আপনার ডাক্তারকে জিজ্ঞেস করুন"),
    // paying
    ("unknown plan", "এই প্ল্যানটি নেই"),
    ("this plan cannot be bought for that many months", "এত মাসের জন্য এই প্ল্যান কেনা যায় না"),
    ("choose a payment method", "টাকা দেওয়ার উপায় বেছে নিন"),
    ("enter the transaction id (letters and numbers)", "ট্রানজ্যাকশন আইডি লিখুন (অক্ষর ও সংখ্যা)"),
    ("this payment is confirmed by the gateway", "এই পেমেন্ট গেটওয়ে নিজেই নিশ্চিত করে"),
    ("this payment is already closed", "এই পেমেন্ট আগেই শেষ হয়ে গেছে"),
];

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn a_refusal_follows_the_reader() {
        assert_eq!(told("enter a name"), "enter a name");
        assert_eq!(speaking(Locale::Bn, async { told("enter a name").into_owned() }).await, "একটি নাম লিখুন");
        assert_eq!(speaking(Locale::En, async { told("enter a name").into_owned() }).await, "enter a name");
        assert_eq!(speaking(Locale::Bn, async { told("an admin's own sentence").into_owned() }).await, "an admin's own sentence");
    }

    #[test]
    fn every_sentence_is_listed_once() {
        let mut known: Vec<&str> = BANGLA.iter().map(|(english, _)| *english).collect();
        known.sort_unstable();
        let all = known.len();
        known.dedup();
        assert_eq!(known.len(), all);
    }
}
