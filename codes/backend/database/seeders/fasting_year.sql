-- Fasting all year: how Bangladesh's times are worked out, its lunar months to the middle of 2029, and the days people fast on.
-- Run by migration 0072 and by the seeder (idempotent). Later corrections are made in Admin, not here.
-- Care minutes: against all 1920 official times of Ramadan 1448, the calculated sehri is then never later and the iftar never earlier.
INSERT INTO time_methods (slug, name, fajr_angle, sehri_care, fajr_care, iftar_care) VALUES
  ('bangladesh', jsonb_build_object('en', 'Bangladesh (sun 18° below the horizon)', 'bn', 'বাংলাদেশ (সূর্য দিগন্তের ১৮° নিচে)'), 18, 4, 3, 3)
ON CONFLICT (slug) DO NOTHING;
UPDATE countries SET time_method = 'bangladesh' WHERE code = 'BD' AND time_method IS NULL;

INSERT INTO sources (key, title, publisher, url, year, kind) VALUES
  ('islamqa-21979', jsonb_build_object('en', 'Voluntary fasting in Islam', 'bn', 'নফল সিয়াম'), 'Islam Question & Answer', 'https://islamqa.info/en/answers/21979', NULL, 'reference'),
  ('islamqa-41633', jsonb_build_object('en', 'Is it recommended to fast 10 days of Dhul Hijjah?', 'bn', 'জিলহজের দশ দিনের সিয়াম'), 'Islam Question & Answer', 'https://islamqa.info/en/answers/41633', NULL, 'reference'),
  ('islamqa-7858', jsonb_build_object('en', 'Should fasting six days of Shawwal be consecutive?', 'bn', 'শাওয়ালের ছয় সিয়াম কি টানা রাখতে হয়?'), 'Islam Question & Answer', 'https://islamqa.info/en/answers/7858', NULL, 'reference'),
  ('islamqa-42106', jsonb_build_object('en', 'Fasting the days of Tashriq', 'bn', 'তাশরিকের দিনগুলোর সিয়াম'), 'Islam Question & Answer', 'https://islamqa.info/en/answers/42106', NULL, 'reference')
ON CONFLICT (key) DO NOTHING;

-- the Umm al-Qura calendar plus one day; it matched Rajab, Ramadan, Shawwal and Dhul Hijjah 1447 in Bangladesh. Expected only: the moon decides.
INSERT INTO hijri_months (country_code, year, month, first_day) VALUES
  ('BD', 1448, 4, '2026-09-13'),
  ('BD', 1448, 5, '2026-10-13'),
  ('BD', 1448, 6, '2026-11-12'),
  ('BD', 1448, 7, '2026-12-11'),
  ('BD', 1448, 8, '2027-01-10'),
  ('BD', 1448, 9, '2027-02-09'),
  ('BD', 1448, 10, '2027-03-10'),
  ('BD', 1448, 11, '2027-04-09'),
  ('BD', 1448, 12, '2027-05-08'),
  ('BD', 1449, 1, '2027-06-07'),
  ('BD', 1449, 2, '2027-07-06'),
  ('BD', 1449, 3, '2027-08-04'),
  ('BD', 1449, 4, '2027-09-03'),
  ('BD', 1449, 5, '2027-10-02'),
  ('BD', 1449, 6, '2027-11-01'),
  ('BD', 1449, 7, '2027-11-30'),
  ('BD', 1449, 8, '2027-12-30'),
  ('BD', 1449, 9, '2028-01-29'),
  ('BD', 1449, 10, '2028-02-27'),
  ('BD', 1449, 11, '2028-03-28'),
  ('BD', 1449, 12, '2028-04-27'),
  ('BD', 1450, 1, '2028-05-26'),
  ('BD', 1450, 2, '2028-06-25'),
  ('BD', 1450, 3, '2028-07-24'),
  ('BD', 1450, 4, '2028-08-23'),
  ('BD', 1450, 5, '2028-09-21'),
  ('BD', 1450, 6, '2028-10-20'),
  ('BD', 1450, 7, '2028-11-19'),
  ('BD', 1450, 8, '2028-12-18'),
  ('BD', 1450, 9, '2029-01-17'),
  ('BD', 1450, 10, '2029-02-15'),
  ('BD', 1450, 11, '2029-03-17'),
  ('BD', 1450, 12, '2029-04-16'),
  ('BD', 1451, 1, '2029-05-15'),
  ('BD', 1451, 2, '2029-06-14')
ON CONFLICT (country_code, year, month) DO NOTHING;

INSERT INTO fast_days (slug, kind, weekday, month, first, last, pick, stance, name, reason, source_id, sort) VALUES
  ('ramadan', 'lunar', NULL::smallint, 9::smallint, 1::smallint, 30::smallint, NULL::smallint, 'obligatory',
   jsonb_build_object('en', 'Ramadan', 'bn', 'রমজান'),
   jsonb_build_object('en', 'The month of fasting. Its first and last day depend on the moon.', 'bn', 'সিয়ামের মাস। শুরু আর শেষ চাঁদের ওপর নির্ভর করে।'),
   NULL, 10),
  ('eid-al-fitr', 'lunar', NULL::smallint, 10::smallint, 1::smallint, 1::smallint, NULL::smallint, 'forbidden',
   jsonb_build_object('en', 'Eid al-Fitr', 'bn', 'ঈদুল ফিতর'),
   jsonb_build_object('en', 'Fasting is not allowed on Eid. If the moon was not seen the evening before, this is still the 30th fast of Ramadan.', 'bn', 'ঈদের দিন সিয়াম রাখা নিষেধ। আগের সন্ধ্যায় চাঁদ দেখা না গেলে এটা রমজানের ৩০তম সিয়াম।'),
   (SELECT id FROM sources WHERE key = 'islamqa-42106'), 20),
  ('eid-al-adha', 'lunar', NULL::smallint, 12::smallint, 10::smallint, 10::smallint, NULL::smallint, 'forbidden',
   jsonb_build_object('en', 'Eid al-Adha', 'bn', 'ঈদুল আজহা'),
   jsonb_build_object('en', 'Fasting is not allowed on Eid.', 'bn', 'ঈদের দিন সিয়াম রাখা নিষেধ।'),
   (SELECT id FROM sources WHERE key = 'islamqa-42106'), 30),
  ('tashriq', 'lunar', NULL::smallint, 12::smallint, 11::smallint, 13::smallint, NULL::smallint, 'forbidden',
   jsonb_build_object('en', 'Days of Tashriq', 'bn', 'তাশরিকের দিন'),
   jsonb_build_object('en', 'The three days after Eid al-Adha are days of eating, drinking and remembering Allah (Muslim 1141). Some pilgrims are an exception.', 'bn', 'ঈদুল আজহার পরের তিন দিন খাওয়া, পান করা আর আল্লাহকে স্মরণের দিন (মুসলিম ১১৪১)। কিছু হাজির জন্য নিয়ম আলাদা।'),
   (SELECT id FROM sources WHERE key = 'islamqa-42106'), 40),
  ('arafah', 'lunar', NULL::smallint, 12::smallint, 9::smallint, 9::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'Day of Arafah', 'bn', 'আরাফার দিন'),
   jsonb_build_object('en', 'The 9th of Dhul Hijjah, for those who are not on Hajj at Arafah (Muslim 1162).', 'bn', 'জিলহজের ৯ তারিখ। হজে গিয়ে যাঁরা আরাফায় আছেন, তাঁদের জন্য নয় (মুসলিম ১১৬২)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-21979'), 50),
  ('ashura', 'lunar', NULL::smallint, 1::smallint, 9::smallint, 10::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'Ashura and the day before', 'bn', 'আশুরা ও আগের দিন'),
   jsonb_build_object('en', 'The 10th of Muharram, with the 9th beside it (Bukhari 2006, Muslim 1132).', 'bn', 'মুহাররমের ১০ তারিখ, সঙ্গে ৯ তারিখ (বুখারি ২০০৬, মুসলিম ১১৩২)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-21979'), 60),
  ('dhul-hijjah-nine', 'lunar', NULL::smallint, 12::smallint, 1::smallint, 9::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'First nine days of Dhul Hijjah', 'bn', 'জিলহজের প্রথম ৯ দিন'),
   jsonb_build_object('en', 'The days before Eid al-Adha (Abu Dawud 2437).', 'bn', 'ঈদুল আজহার আগের দিনগুলো (আবু দাউদ ২৪৩৭)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-41633'), 70),
  ('shawwal-six', 'lunar', NULL::smallint, 10::smallint, 2::smallint, 30::smallint, 6::smallint, 'sunnah',
   jsonb_build_object('en', 'Six days of Shawwal', 'bn', 'শাওয়ালের ৬ সিয়াম'),
   jsonb_build_object('en', 'Any six days of the month after Eid, together or apart (Muslim 1164).', 'bn', 'ঈদের পর মাসের যেকোনো ৬ দিন, টানা বা আলাদা আলাদা (মুসলিম ১১৬৪)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-7858'), 80),
  ('ayyam-al-bid', 'lunar', NULL::smallint, NULL::smallint, 13::smallint, 15::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'Ayyam al-Bid', 'bn', 'আইয়ামে বীজ'),
   jsonb_build_object('en', 'The 13th, 14th and 15th of a lunar month, around the full moon (Nasai 2424).', 'bn', 'চান্দ্র মাসের ১৩, ১৪ ও ১৫ তারিখ, পূর্ণিমার আশপাশে (নাসাঈ ২৪২৪)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-21979'), 90),
  ('monday', 'weekly', 1::smallint, NULL::smallint, NULL::smallint, NULL::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'Monday', 'bn', 'সোমবার'),
   jsonb_build_object('en', 'The Prophet (peace be upon him) said he was born on a Monday and revelation came to him on that day (Muslim 1162).', 'bn', 'নবীজি (সা.) বলেছেন, সোমবারে তাঁর জন্ম, আর এই দিনেই তাঁর কাছে ওহি এসেছে (মুসলিম ১১৬২)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-21979'), 100),
  ('thursday', 'weekly', 4::smallint, NULL::smallint, NULL::smallint, NULL::smallint, NULL::smallint, 'sunnah',
   jsonb_build_object('en', 'Thursday', 'bn', 'বৃহস্পতিবার'),
   jsonb_build_object('en', 'Deeds are presented on Mondays and Thursdays, and the Prophet (peace be upon him) liked to be fasting then (Nasai 2358).', 'bn', 'সোম ও বৃহস্পতিবার আমল পেশ করা হয়। নবীজি (সা.) তখন সিয়াম অবস্থায় থাকতে পছন্দ করতেন (নাসাঈ ২৩৫৮)।'),
   (SELECT id FROM sources WHERE key = 'islamqa-21979'), 110)
ON CONFLICT (slug) DO NOTHING;
