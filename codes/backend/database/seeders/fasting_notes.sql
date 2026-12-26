-- Fasting notes for Ramadan: the neutral line, draft notes for conditions, cautions for pregnancy, age and medicines, and the next season.
-- General guidance: never a dose, never "you may" or "you may not" fast. Drafts are hidden until a medical reviewer marks them.
-- Run by migration 0068 and by the seeder (idempotent).
INSERT INTO sources (key, title, publisher, url, year, kind) VALUES
  ('who-emro-ramadan', jsonb_build_object('en', 'Stay healthy during Ramadan', 'bn', 'রমজানে সুস্থ থাকুন'), 'WHO Eastern Mediterranean',
   'https://www.emro.who.int/noncommunicable-diseases/campaigns/stay-healthy-during-ramadan.html', NULL, 'patient_info')
ON CONFLICT (key) DO NOTHING;

-- the publisher's own host no longer answers; the federation serves the same guideline
UPDATE sources SET url = 'https://idf.org/news-and-resources/resources/diabetes-and-ramadan-practical-guidelines-2021/'
WHERE key = 'idf-dar-2021' AND url LIKE 'https://www.daralliance.org/%';

UPDATE diet_modes SET unsure_note = jsonb_build_object('en', 'Ask your doctor before fasting.', 'bn', 'সিয়াম পালনের আগে ডাক্তারকে জিজ্ঞেস করুন।')
WHERE slug = 'ramadan' AND unsure_note IS NULL;

INSERT INTO diet_mode_conditions (mode_id, condition_id, stance, reason, source_id, active)
SELECT mode.id, condition.id, pick.stance, jsonb_build_object('en', pick.en, 'bn', pick.bn), (SELECT id FROM sources WHERE key = pick.source), false
FROM diet_modes AS mode JOIN (VALUES
  ('hypertension', 'doctor_first', 'Many people whose blood pressure is under control can fast, but decide it with your doctor and ask when to take your tablets. Keep salty iftar snacks and pickles low.', 'রক্তচাপ নিয়ন্ত্রণে থাকলে অনেকেই সিয়াম পালন করতে পারেন, তবে সিদ্ধান্তটা ডাক্তারের সঙ্গে নিন এবং ওষুধ কখন খাবেন জেনে নিন। ইফতারে নোনতা নাস্তা ও আচার কম খান।', 'who-emro-ramadan'),
  ('anaemia', 'doctor_first', 'Ask your doctor if you are well enough to fast. Eat iron-rich food at sehri and dinner, and keep tea and coffee away from those meals.', 'শরীর সিয়াম পালনের মতো আছে কি না ডাক্তারকে জিজ্ঞেস করুন। সেহরি ও রাতের খাবারে আয়রনযুক্ত খাবার খান, আর সেই খাবারের সঙ্গে চা-কফি নয়।', 'nhs-iron-anaemia'),
  ('high-cholesterol', 'caution', 'The risk is in fried and fatty iftar, not in the fast. Choose fish, dal, vegetables and fruit.', 'ঝুঁকি সিয়ামে নয়, ভাজা ও চর্বিযুক্ত ইফতারে। মাছ, ডাল, সবজি ও ফল বেছে নিন।', 'nhs-cholesterol'),
  ('gout', 'caution', 'Drinking too little can bring on an attack. Spread water from iftar to sehri and avoid a heavy meat dinner.', 'পানি কম খেলে ব্যথা বাড়তে পারে। ইফতার থেকে সেহরি পর্যন্ত ভাগ করে পানি খান, আর রাতে বেশি মাংস নয়।', 'nhs-gout'),
  ('acid-reflux', 'caution', 'Break the fast with a small meal, eat slowly, and leave time between dinner and lying down.', 'অল্প খাবার দিয়ে ইফতার করুন, ধীরে খান, আর রাতের খাবারের পরপরই শোবেন না।', 'nhs-reflux'),
  ('pcos', 'caution', 'Keep iftar light and low in sugar, and do not skip sehri. If you take medicine for PCOS, ask your doctor when to take it.', 'ইফতার হালকা ও কম মিষ্টি রাখুন, সেহরি বাদ দেবেন না। পিসিওএসের ওষুধ খেলে কখন খাবেন ডাক্তারকে জিজ্ঞেস করুন।', 'nhs-pmos')
) AS pick(condition, stance, en, bn, source) ON mode.slug = 'ramadan'
JOIN conditions AS condition ON condition.slug = pick.condition
ON CONFLICT (mode_id, condition_id) DO NOTHING;

INSERT INTO diet_mode_cautions (mode_id, basis, key, title, stance, reason, source_id)
SELECT mode.id, pick.basis, pick.key, jsonb_build_object('en', pick.title_en, 'bn', pick.title_bn), pick.stance,
       jsonb_build_object('en', pick.en, 'bn', pick.bn), (SELECT id FROM sources WHERE key = pick.source)
FROM diet_modes AS mode JOIN (VALUES
  ('pregnancy', 'pregnant', 'Pregnancy', 'গর্ভাবস্থা', 'doctor_first', 'Decide with your doctor or midwife: it depends on your health and on the pregnancy.', 'ডাক্তার বা ধাত্রীর সঙ্গে কথা বলে সিদ্ধান্ত নিন: এটা আপনার স্বাস্থ্য ও গর্ভাবস্থার ওপর নির্ভর করে।', 'who-emro-ramadan'),
  ('pregnancy', 'breastfeeding', 'Breastfeeding', 'বুকের দুধ খাওয়ানো', 'doctor_first', 'Decide with your doctor. If you fast, never skip sehri and drink enough through the night.', 'ডাক্তারের সঙ্গে কথা বলে সিদ্ধান্ত নিন। সিয়াম পালন করলে সেহরি বাদ দেবেন না, রাতে যথেষ্ট পানি খান।', 'who-emro-ramadan'),
  ('age_group', 'child', 'Children', 'শিশু', 'doctor_first', 'Ask a doctor before a child fasts. A child who fasts needs sehri, water at night, and an adult watching.', 'শিশু সিয়াম পালনের আগে ডাক্তারকে জিজ্ঞেস করুন। তার সেহরি, রাতে পানি আর বড়দের নজর দরকার।', 'who-emro-ramadan'),
  ('age_group', 'teen', 'Teenagers', 'কিশোর-কিশোরী', 'caution', 'Never skip sehri, and drink enough between iftar and sehri.', 'সেহরি বাদ দেবেন না, আর ইফতার থেকে সেহরির মধ্যে যথেষ্ট পানি খান।', 'who-emro-ramadan'),
  ('age_group', 'senior', 'Older people', 'বয়স্ক মানুষ', 'doctor_first', 'Ask your doctor first, above all if you take medicine every day. Never skip sehri.', 'আগে ডাক্তারকে জিজ্ঞেস করুন, বিশেষ করে রোজ ওষুধ খেলে। সেহরি বাদ দেবেন না।', 'who-emro-ramadan'),
  ('generic', 'insulin', 'Insulin', 'ইনসুলিন', 'doctor_first', 'Blood sugar can fall too low while you fast. See your doctor before Ramadan for a plan; do not change insulin on your own.', 'সিয়ামে রক্তে শর্করা খুব কমে যেতে পারে। রমজানের আগে ডাক্তারের কাছ থেকে পরিকল্পনা নিন; নিজে নিজে ইনসুলিন বদলাবেন না।', 'idf-dar-2021'),
  ('generic', 'gliclazide', 'Gliclazide', 'গ্লিক্লাজাইড', 'doctor_first', 'Blood sugar can fall too low while you fast. See your doctor before Ramadan; do not change the medicine on your own.', 'সিয়ামে রক্তে শর্করা খুব কমে যেতে পারে। রমজানের আগে ডাক্তার দেখান; নিজে নিজে ওষুধ বদলাবেন না।', 'idf-dar-2021'),
  ('generic', 'empagliflozin', 'Empagliflozin', 'এমপাগ্লিফ্লোজিন', 'doctor_first', 'This medicine makes you pass more urine, so a day without water needs a doctor''s advice first.', 'এই ওষুধে প্রস্রাব বেশি হয়, তাই সারা দিন পানি ছাড়া থাকার আগে ডাক্তারের পরামর্শ দরকার।', 'nhs-empagliflozin')
) AS pick(basis, key, title_en, title_bn, stance, en, bn, source) ON mode.slug = 'ramadan'
ON CONFLICT (mode_id, basis, key) DO NOTHING;

-- Islamic Foundation Bangladesh: 9 February 2027 expected, subject to the moon
INSERT INTO fast_seasons (mode_id, country_code, hijri_year, first_day, days, status)
SELECT id, 'BD', 1448, '2027-02-09', 30, 'expected' FROM diet_modes WHERE slug = 'ramadan'
ON CONFLICT (mode_id, country_code, hijri_year) DO NOTHING;

-- Ramadan is open to every account now, so the paid plan no longer sells it
UPDATE tiers SET summary = replace(replace(summary::text, 'Ramadan and 16:8 eating', '16:8 eating'), 'রমজান ও ১৬:৮ খাওয়ার ধরন', '১৬:৮ খাওয়ার ধরন')::jsonb
WHERE summary::text LIKE '%Ramadan and 16:8 eating%' OR summary::text LIKE '%রমজান ও ১৬:৮ খাওয়ার ধরন%';
