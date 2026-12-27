//! Titles and descriptions of the pages that have no subject of their own (lists, tools, sign-in), in both languages. A page about one thing
//! gets its words from the catalogue (services/shell.rs).
use crate::app::enums::Locale;

pub struct Said {
    pub title: &'static str,
    pub description: &'static str,
}

pub struct PlainPage {
    pub path: &'static str,
    /// the source file of the page's own code; empty when the app's first file draws it
    pub module: &'static str,
    /// search engines may keep it
    pub is_public: bool,
    en: Said,
    bn: Said,
}

impl PlainPage {
    pub fn said(&self, locale: Locale) -> &Said {
        if locale == Locale::Bn { &self.bn } else { &self.en }
    }
}

const fn open(path: &'static str, module: &'static str, en: (&'static str, &'static str), bn: (&'static str, &'static str)) -> PlainPage {
    PlainPage { path, module, is_public: true, en: Said { title: en.0, description: en.1 }, bn: Said { title: bn.0, description: bn.1 } }
}

/// A page for one person: a name for the tab, and never in a search engine.
const fn own(path: &'static str, module: &'static str, en: &'static str, bn: &'static str) -> PlainPage {
    PlainPage { path, module, is_public: false, en: Said { title: en, description: "" }, bn: Said { title: bn, description: "" } }
}

pub const PAGES: [PlainPage; 19] = [
    open(
        "/",
        "",
        ("Pathya: what to eat with a health condition", "What to eat, when to eat it and what to cut down on, for diabetes, blood pressure, asthma and other conditions. Food of Bangladesh, in Bangla and English."),
        ("পথ্য: কোন রোগে কী খাবেন", "ডায়াবেটিস, রক্তচাপ, হাঁপানি ও অন্যান্য রোগে কী খাবেন, কখন খাবেন আর কী কমাবেন। বাংলাদেশের খাবার, বাংলা ও ইংরেজিতে।"),
    ),
    open(
        "/plan",
        "src/pages/Plan.tsx",
        ("A food plan for your condition", "Pick your conditions and get a day of meals made of the food of Bangladesh: what to eat more of, what to go easy on and what to leave out."),
        ("আপনার রোগের জন্য খাবারের প্ল্যান", "রোগ বেছে নিন, বাংলাদেশের খাবার দিয়ে সারা দিনের প্ল্যান পান: কী বেশি খাবেন, কী কম খাবেন, কী বাদ দেবেন।"),
    ),
    open(
        "/fasting",
        "src/pages/Fasting.tsx",
        ("Suhoor and iftar times, and what to eat", "Suhoor and iftar times for every district of Bangladesh, the fasts of the year, and meals for a fasting day with diabetes, blood pressure or acidity."),
        ("সুহুর ও ইফতারের সময়, আর কী খাবেন", "বাংলাদেশের প্রতিটি জেলার সুহুর ও ইফতারের সময়, সারা বছরের সিয়াম, আর ডায়াবেটিস, রক্তচাপ বা অ্যাসিডিটি নিয়ে সিয়ামের দিনের খাবার।"),
    ),
    open(
        "/foods",
        "src/pages/Foods.tsx",
        ("Foods of Bangladesh: calories and which condition they suit", "Rice, dal, fish, shak, fruit and more: calories, glycemic index, season, and for which condition each food is good or better left."),
        ("বাংলাদেশের খাবার: ক্যালরি আর কোন রোগে মানায়", "ভাত, ডাল, মাছ, শাক, ফল: কত ক্যালরি, গ্লাইসেমিক ইনডেক্স কত, কোন ঋতুর, আর কোন রোগে ভালো বা বাদ দেওয়াই ভালো।"),
    ),
    open(
        "/recipes",
        "src/pages/Recipes.tsx",
        ("Healthy Bangladeshi recipes", "Home dishes of Bangladesh with less oil and salt, step by step with timers, and how each one sits with diabetes, blood pressure and other conditions."),
        ("স্বাস্থ্যকর বাংলাদেশি রেসিপি", "কম তেল ও লবণে ঘরের রান্না, টাইমারসহ ধাপে ধাপে, আর ডায়াবেটিস, রক্তচাপ ও অন্যান্য রোগে কোনটি কেমন।"),
    ),
    open(
        "/recipes/make",
        "src/pages/RecipeMaker.tsx",
        ("Calorie counter for home cooking", "Add what goes into your pot and see the calories, protein, carbohydrate and fat of one serving, and how the dish sits with your condition."),
        ("ঘরের রান্নার ক্যালরি হিসাব", "হাঁড়িতে কী কী দিচ্ছেন লিখুন, দেখুন এক জনের ভাগে কত ক্যালরি, আমিষ, শর্করা ও চর্বি, আর আপনার রোগে রান্নাটি কেমন।"),
    ),
    open(
        "/recipes/idea",
        "src/pages/Idea.tsx",
        ("What shall I cook today? A dish for your mood", "Tired, in a hurry, a rainy day or something to celebrate: say how you feel and get a dish of Bangladesh with steps, timers and calories."),
        ("আজ কী রাঁধব? মন বুঝে রান্না", "ক্লান্ত, হাতে সময় কম, বৃষ্টির দিন বা বিশেষ কিছু: কেমন লাগছে বলুন, ধাপ, টাইমার আর ক্যালরিসহ একটি দেশি রান্না পান।"),
    ),
    open(
        "/medicines",
        "src/pages/Medicines.tsx",
        ("Medicines and food: with a meal or without", "How common medicines stand to food, what to keep apart from them, and which do not go well together. General information, no doses."),
        ("ওষুধ ও খাবার: খাওয়ার আগে না পরে", "পরিচিত ওষুধ খাবারের সঙ্গে কীভাবে খেতে হয়, কী থেকে দূরে রাখবেন, আর কোনটির সঙ্গে কোনটি মানায় না। সাধারণ তথ্য, মাত্রা নয়।"),
    ),
    open(
        "/read",
        "src/pages/Read.tsx",
        ("Articles on food and health", "Short, plain articles with their sources: what to eat with a condition, reading labels, feeding a baby, and habits that last."),
        ("খাবার ও স্বাস্থ্য নিয়ে লেখা", "উৎসসহ ছোট ও সহজ লেখা: কোন রোগে কী খাবেন, প্যাকেটের লেখা পড়া, শিশুর খাবার, আর টিকে থাকার মতো অভ্যাস।"),
    ),
    open(
        "/tools/bmi",
        "src/pages/Bmi.tsx",
        ("BMI calculator for Bangladesh", "Work out your BMI from height and weight, with the limits the WHO gives for Asian people, and what the number does and does not say."),
        ("বিএমআই হিসাব", "উচ্চতা ও ওজন দিয়ে বিএমআই বের করুন, এশিয়ার মানুষের জন্য বিশ্ব স্বাস্থ্য সংস্থার সীমা ধরে, আর জানুন সংখ্যাটি কী বলে, কী বলে না।"),
    ),
    open(
        "/pricing",
        "src/pages/Pricing.tsx",
        ("Plans and prices", "What Pathya gives for free, and what a paid plan adds."),
        ("প্ল্যান ও দাম", "পথ্যে কী কী বিনা মূল্যে, আর টাকা দিলে বাড়তি কী পাবেন।"),
    ),
    own("/planner", "src/pages/Planner.tsx", "My meals", "আমার খাবার"),
    own("/login", "src/pages/Auth.tsx", "Sign in", "সাইন ইন"),
    own("/register", "src/pages/Auth.tsx", "Create an account", "অ্যাকাউন্ট খুলুন"),
    own("/forgot", "src/pages/Auth.tsx", "Forgotten password", "পাসওয়ার্ড ভুলে গেছেন"),
    own("/reset", "src/pages/Auth.tsx", "New password", "নতুন পাসওয়ার্ড"),
    own("/account", "src/pages/Account.tsx", "Account", "অ্যাকাউন্ট"),
    own("/welcome", "src/pages/Account.tsx", "Account", "অ্যাকাউন্ট"),
    own("/recipes/idea/cook", "src/pages/IdeaCook.tsx", "Cook", "রান্না"),
];

pub fn plain(path: &str) -> Option<&'static PlainPage> {
    PAGES.iter().find(|page| page.path == path)
}

/// The words around a subject's name, so that a title says what the page is about.
pub struct Around {
    pub condition: fn(&str) -> String,
    pub food: fn(&str) -> String,
    pub recipe: fn(&str) -> String,
    pub medicine: fn(&str) -> String,
}

pub fn around(locale: Locale) -> Around {
    match locale {
        Locale::Bn => Around {
            condition: |name| format!("{name}: কী খাবেন, কী বাদ দেবেন"),
            food: |name| format!("{name}: ক্যালরি, পুষ্টি আর কোন রোগে মানায়"),
            recipe: |name| format!("{name}: রেসিপি"),
            medicine: |name| format!("{name}: খাবারের সঙ্গে না খালি পেটে"),
        },
        Locale::En => Around {
            condition: |name| format!("{name}: what to eat and what to avoid"),
            food: |name| format!("{name}: calories, nutrition and who it suits"),
            recipe: |name| format!("{name}: recipe"),
            medicine: |name| format!("{name}: with food or without"),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// About what a results page shows: longer is cut there.
    #[test]
    fn every_open_page_has_words_of_a_good_length_in_both_languages() {
        for page in PAGES.iter().filter(|page| page.is_public) {
            for said in [page.said(Locale::En), page.said(Locale::Bn)] {
                assert!((10..=65).contains(&said.title.chars().count()), "{}: {}", page.path, said.title);
                assert!((50..=165).contains(&said.description.chars().count()), "{}: {} {}", page.path, said.description.chars().count(), said.description);
            }
        }
    }

    #[test]
    fn no_address_and_no_title_is_there_twice() {
        for (at, page) in PAGES.iter().enumerate() {
            assert!(PAGES[at + 1..].iter().all(|other| other.path != page.path && (!page.is_public || other.said(Locale::En).title != page.said(Locale::En).title)), "{}", page.path);
        }
    }
}
