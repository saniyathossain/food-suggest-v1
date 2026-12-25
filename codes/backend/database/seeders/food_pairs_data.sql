-- Food combinations 2026-12-04 (migration 0060 and the seeder). General nutrition facts only, in both languages: what helps the body
-- take up a nutrient, what is a balanced plate, what stacks salt, sugar or fat, and what to keep a couple of hours apart. No doses, no
-- treatment. Slugs that do not exist are skipped. Idempotent.
INSERT INTO food_pairs (first_food_id, second_food_id, relation, reason, source_id)
SELECT LEAST(first.id, second.id), GREATEST(first.id, second.id), pair.relation,
       jsonb_build_object('en', pair.en, 'bn', pair.bn),
       (SELECT id FROM sources WHERE url = pair.source_url)
FROM (VALUES
  -- pairs well: a balanced plate
  ('white-rice', 'masoor-dal', 'pairs_well', 'Rice and lentils together give a fuller set of amino acids than either alone, with fibre from the dal.', 'ভাত আর ডাল একসাথে খেলে একা খাওয়ার চেয়ে বেশি রকম অ্যামিনো অ্যাসিড পাওয়া যায়, ডালে থাকে আঁশ।', NULL),
  ('white-rice', 'moong-dal', 'pairs_well', 'Rice with moong dal is a light, complete-protein meal that is easy to digest.', 'মুগ ডালের সাথে ভাত হালকা, সম্পূর্ণ প্রোটিনের খাবার, সহজে হজম হয়।', NULL),
  ('red-rice', 'masoor-dal', 'pairs_well', 'Red rice adds fibre, the dal adds protein: a slower-digesting plate than white rice alone.', 'লাল চালে আঁশ, ডালে প্রোটিন: শুধু সাদা ভাতের চেয়ে ধীরে হজম হয়।', NULL),
  ('rajma', 'red-rice', 'pairs_well', 'Beans and a whole grain together make a complete protein with plenty of fibre.', 'রাজমা আর লাল চাল একসাথে সম্পূর্ণ প্রোটিন দেয়, সাথে অনেক আঁশ।', NULL),
  ('atta-ruti', 'masoor-dal', 'pairs_well', 'Whole-wheat ruti with dal is a classic plate: grain and pulse complete each other.', 'আটার রুটি আর ডাল পরিচিত জুটি: শস্য আর ডাল একে অপরের ঘাটতি পূরণ করে।', NULL),
  ('atta-ruti', 'moong-dal', 'pairs_well', 'Whole-wheat ruti with moong dal keeps the plate light and filling.', 'আটার রুটি আর মুগ ডাল প্লেট হালকা রাখে, পেট ভরে।', NULL),
  ('chola', 'atta-ruti', 'pairs_well', 'Chickpeas with whole-wheat ruti give protein and fibre that keep you full for longer.', 'ছোলা আর আটার রুটি প্রোটিন ও আঁশ দেয়, অনেকক্ষণ পেট ভরা থাকে।', NULL),
  ('white-rice', 'rui-fish', 'pairs_well', 'Fish with rice puts lean protein next to the carbohydrate, the everyday Bengali plate.', 'ভাতের সাথে মাছ: শর্করার পাশে চর্বিহীন প্রোটিন, রোজকার বাঙালি থালা।', NULL),
  ('oats', 'banana', 'pairs_well', 'Oats with banana: slow fibre plus natural sweetness, so no added sugar is needed.', 'ওটসের সাথে কলা: ধীরে হজম হওয়া আঁশ আর প্রাকৃতিক মিষ্টি, বাড়তি চিনি লাগে না।', NULL),
  ('oats', 'milk', 'pairs_well', 'Oats cooked in milk add protein and calcium to a fibre-rich breakfast.', 'দুধে রান্না ওটস আঁশের সাথে প্রোটিন ও ক্যালসিয়াম যোগ করে।', NULL),
  ('oats', 'chia-seeds', 'pairs_well', 'Chia adds more fibre and healthy fat to oats and swells to keep you full.', 'ওটসে চিয়া যোগ করলে আঁশ ও ভালো চর্বি বাড়ে, ফুলে ওঠে বলে পেট ভরা থাকে।', 'https://nutritionsource.hsph.harvard.edu/food-features/chia-seeds/'),
  ('greek-yogurt', 'blueberry', 'pairs_well', 'Protein from the yogurt with the fibre and antioxidants of berries makes a filling snack.', 'টকদইয়ের প্রোটিন আর বেরির আঁশ ও অ্যান্টিঅক্সিডেন্ট মিলে পেট ভরা নাস্তা।', NULL),
  ('greek-yogurt', 'flaxseed', 'pairs_well', 'Ground flaxseed in yogurt adds fibre and plant omega-3.', 'দইয়ে গুঁড়া তিসি আঁশ ও উদ্ভিজ্জ ওমেগা-৩ যোগ করে।', 'https://www.nccih.nih.gov/health/flaxseed-and-flaxseed-oil'),
  ('doi', 'cucumber', 'pairs_well', 'Cool, light and hydrating: yogurt with cucumber is a gentle side next to spicy food.', 'ঠান্ডা, হালকা, পানিভরা: ঝাল খাবারের পাশে দই-শসা মৃদু সঙ্গী।', NULL),
  ('milk', 'dates', 'pairs_well', 'Milk with dates is a traditional, energy-dense snack; dates bring fibre and potassium.', 'দুধের সাথে খেজুর ঐতিহ্যবাহী শক্তি-ভরা নাস্তা; খেজুরে আঁশ ও পটাশিয়াম আছে।', NULL),
  ('milk', 'banana', 'pairs_well', 'Banana with milk gives carbohydrate with protein, a gentle snack before activity.', 'দুধের সাথে কলা শর্করার সাথে প্রোটিন দেয়, কাজের আগে হালকা নাস্তা।', NULL),
  ('banana', 'peanut-butter', 'pairs_well', 'Fruit sugar slowed by the protein and fat of peanut butter keeps energy steadier.', 'চিনাবাদামের মাখনের প্রোটিন ও চর্বি ফলের চিনির শোষণ ধীর করে, শক্তি স্থির থাকে।', NULL),
  ('apple', 'peanut-butter', 'pairs_well', 'Apple fibre with peanut butter protein makes a filling snack that does not spike sugar fast.', 'আপেলের আঁশ ও চিনাবাদামের মাখনের প্রোটিন পেট ভরায়, চিনি দ্রুত বাড়ায় না।', NULL),
  ('brown-bread', 'egg', 'pairs_well', 'Wholegrain bread with egg: fibre and protein for a longer-lasting breakfast.', 'আস্ত শস্যের রুটি আর ডিম: আঁশ ও প্রোটিন, নাস্তার শক্তি দীর্ঘক্ষণ থাকে।', NULL),
  ('brown-bread', 'peanut-butter', 'pairs_well', 'Wholegrain bread with a thin spread of peanut butter adds protein to a quick breakfast.', 'আস্ত শস্যের রুটিতে পাতলা চিনাবাদামের মাখন তাড়াহুড়োর নাস্তায় প্রোটিন যোগ করে।', NULL),
  ('egg', 'tomato', 'pairs_well', 'Egg with tomato: protein with vitamin C and lycopene, quick and light.', 'ডিম আর টমেটো: প্রোটিনের সাথে ভিটামিন সি ও লাইকোপিন, দ্রুত ও হালকা।', NULL),
  ('cucumber', 'tomato', 'pairs_well', 'A simple raw salad: water, fibre and vitamin C with almost no calories.', 'সহজ কাঁচা সালাদ: পানি, আঁশ ও ভিটামিন সি, ক্যালরি প্রায় নেই।', NULL),
  ('salmon', 'broccoli', 'pairs_well', 'Oily fish with a green vegetable: omega-3 fat next to fibre, folate and vitamin C.', 'তৈলাক্ত মাছের সাথে সবুজ সবজি: ওমেগা-৩ চর্বির পাশে আঁশ, ফোলেট ও ভিটামিন সি।', NULL),
  ('broiler-chicken', 'broccoli', 'pairs_well', 'Lean chicken with broccoli: protein with fibre and vitamins on a low-fat plate.', 'চর্বিহীন মুরগির সাথে ব্রকলি: কম চর্বির থালায় প্রোটিন, আঁশ ও ভিটামিন।', NULL),
  ('tofu', 'broccoli', 'pairs_well', 'Tofu with broccoli: plant protein and calcium with fibre.', 'টফুর সাথে ব্রকলি: উদ্ভিজ্জ প্রোটিন ও ক্যালসিয়ামের সাথে আঁশ।', NULL),
  ('quinoa', 'chola', 'pairs_well', 'Two protein-rich plant foods together; fibre-heavy, filling and slow to digest.', 'দুটি প্রোটিনসমৃদ্ধ উদ্ভিজ্জ খাবার একসাথে; আঁশে ভরা, ধীরে হজম হয়।', NULL),
  ('lettuce', 'olive-oil', 'pairs_well', 'A little oil on salad greens helps the body take up their fat-soluble vitamins (K, A, E).', 'সালাদের পাতায় সামান্য তেল তাতে থাকা চর্বিতে দ্রবণীয় ভিটামিন (কে, এ, ই) শোষণে সাহায্য করে।', NULL),
  -- boosts absorption
  ('turmeric', 'black-pepper', 'boosts_absorption', 'Piperine in black pepper increases how much curcumin from turmeric the body takes up.', 'গোলমরিচের পিপারিন হলুদের কারকিউমিন শরীরে বেশি শোষণ হতে সাহায্য করে।', NULL),
  ('masoor-dal', 'kagoji-lebu', 'boosts_absorption', 'Vitamin C from lemon helps the body take up the non-haem iron in lentils.', 'লেবুর ভিটামিন সি ডালের নন-হিম আয়রন শরীরে শোষণ হতে সাহায্য করে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('palong-shak', 'kagoji-lebu', 'boosts_absorption', 'Squeezing lemon over iron-rich greens helps the body absorb their iron.', 'আয়রনসমৃদ্ধ শাকে লেবু চিপলে আয়রন শোষণ বাড়ে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('lal-shak', 'kagoji-lebu', 'boosts_absorption', 'Lemon (vitamin C) with red amaranth helps the body absorb the iron in the leaves.', 'লাল শাকের সাথে লেবু (ভিটামিন সি) পাতার আয়রন শোষণে সাহায্য করে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('moong-dal', 'guava', 'boosts_absorption', 'Guava is very rich in vitamin C: eaten with a lentil meal it helps iron take-up.', 'পেয়ারায় ভিটামিন সি অনেক বেশি; ডালের খাবারের সাথে খেলে আয়রন শোষণে সাহায্য করে।', 'https://www.who.int/news-room/fact-sheets/detail/anaemia'),
  ('chola', 'orange', 'boosts_absorption', 'Vitamin C from orange helps the body take up the iron in chickpeas.', 'কমলার ভিটামিন সি ছোলার আয়রন শোষণে সাহায্য করে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('rajma', 'kagoji-lebu', 'boosts_absorption', 'A squeeze of lemon on beans helps the iron in them get absorbed.', 'রাজমায় একটু লেবু চিপলে এর আয়রন শোষণ বাড়ে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('masoor-dal', 'amloki', 'boosts_absorption', 'Amla is a rich source of vitamin C, which helps the body take up iron from the dal.', 'আমলকী ভিটামিন সি-র ভালো উৎস, যা ডালের আয়রন শোষণে সাহায্য করে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('masoor-dal', 'capsicum', 'boosts_absorption', 'Capsicum is high in vitamin C; cooked into a lentil meal it supports iron absorption.', 'ক্যাপসিকামে ভিটামিন সি বেশি; ডালের সাথে রান্না করলে আয়রন শোষণে সহায়ক।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('tomato', 'olive-oil', 'boosts_absorption', 'Lycopene in tomato is fat-soluble: a little oil lets the body take up more of it.', 'টমেটোর লাইকোপিন চর্বিতে দ্রবণীয়: সামান্য তেল থাকলে শরীর বেশি শোষণ করে।', NULL),
  ('carrot', 'olive-oil', 'boosts_absorption', 'Beta-carotene in carrot is fat-soluble: a little oil helps the body take up more of it.', 'গাজরের বিটা-ক্যারোটিন চর্বিতে দ্রবণীয়: সামান্য তেল শোষণ বাড়ায়।', NULL),
  ('carrot', 'ghee', 'boosts_absorption', 'A little ghee with carrot helps the body take up the fat-soluble carotene.', 'গাজরের সাথে সামান্য ঘি চর্বিতে দ্রবণীয় ক্যারোটিন শোষণে সাহায্য করে।', NULL),
  ('avocado', 'tomato', 'boosts_absorption', 'The healthy fat in avocado helps the body take up the lycopene in tomato.', 'অ্যাভোকাডোর ভালো চর্বি টমেটোর লাইকোপিন শোষণে সাহায্য করে।', NULL),
  ('green-tea', 'lemon', 'boosts_absorption', 'Vitamin C in lemon keeps more of the tea''s catechins available to the body.', 'লেবুর ভিটামিন সি চায়ের ক্যাটেচিন বেশি কার্যকর রাখে।', 'https://www.nccih.nih.gov/health/green-tea'),
  ('moringa-leaves', 'lemon', 'boosts_absorption', 'Vitamin C from lemon helps the body absorb the iron in moringa leaves.', 'লেবুর ভিটামিন সি সজনে পাতার আয়রন শোষণে সাহায্য করে।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  -- keep apart: tannins and caffeine reduce iron take-up
  ('black-tea', 'masoor-dal', 'keep_apart', 'Tannins in tea reduce how much plant iron the body absorbs: have tea an hour or two before or after a lentil meal.', 'চায়ের ট্যানিন উদ্ভিজ্জ আয়রন শোষণ কমায়: ডালের খাবারের এক-দুই ঘণ্টা আগে বা পরে চা খান।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('black-tea', 'palong-shak', 'keep_apart', 'Tannins in tea reduce iron absorption from greens: keep a gap between them.', 'চায়ের ট্যানিন শাকের আয়রন শোষণ কমায়: দুটির মাঝে ব্যবধান রাখুন।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('black-tea', 'chola', 'keep_apart', 'Tea with a chickpea meal lowers iron absorption: have it later.', 'ছোলার খাবারের সাথে চা আয়রন শোষণ কমায়: পরে খান।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('milk-tea', 'masoor-dal', 'keep_apart', 'Milk tea with a meal reduces iron absorption (tannins and calcium): leave an hour or two.', 'খাবারের সাথে দুধ-চা আয়রন শোষণ কমায় (ট্যানিন ও ক্যালসিয়াম): এক-দুই ঘণ্টা ব্যবধান রাখুন।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('coffee', 'masoor-dal', 'keep_apart', 'Coffee with a meal lowers iron absorption: have it an hour or two apart.', 'খাবারের সাথে কফি আয়রন শোষণ কমায়: এক-দুই ঘণ্টা আগে-পরে খান।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('coffee', 'moong-dal', 'keep_apart', 'Coffee with a lentil meal lowers iron absorption: have it later.', 'ডালের খাবারের সাথে কফি আয়রন শোষণ কমায়: পরে খান।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  ('green-tea', 'masoor-dal', 'keep_apart', 'Green tea tannins also reduce iron take-up: keep it away from the dal meal.', 'গ্রিন টি-র ট্যানিনও আয়রন শোষণ কমায়: ডালের খাবার থেকে আলাদা রাখুন।', 'https://www.nhs.uk/conditions/iron-deficiency-anaemia/'),
  -- avoid together: stacking salt, sugar, fat or stimulants
  ('achar', 'shutki', 'avoid_together', 'Both are very salty; together they stack a lot of sodium in one meal, which matters for blood pressure.', 'দুটোই খুব নোনতা; একসাথে এক বেলায় অনেক সোডিয়াম জমে, যা রক্তচাপের জন্য গুরুত্বপূর্ণ।', 'https://www.who.int/news-room/fact-sheets/detail/salt-reduction'),
  ('iodized-salt', 'achar', 'avoid_together', 'Pickle is already salty: extra salt on the plate adds sodium that is easy to overshoot.', 'আচার এমনিতেই নোনতা: পাতে বাড়তি লবণ সোডিয়াম সহজে বেশি করে ফেলে।', 'https://www.who.int/news-room/fact-sheets/detail/salt-reduction'),
  ('iodized-salt', 'shutki', 'avoid_together', 'Dried fish is heavily salted: do not add more salt to it.', 'শুঁটকি আগেই প্রচুর লবণ দেওয়া: এতে আর লবণ দেবেন না।', 'https://www.who.int/news-room/fact-sheets/detail/salt-reduction'),
  ('iodized-salt', 'chanachur', 'avoid_together', 'A salty snack with extra salt (or salted food) adds sodium fast: choose one.', 'নোনতা নাস্তার সাথে বাড়তি লবণ বা নোনতা খাবার দ্রুত সোডিয়াম বাড়ায়: একটিই বেছে নিন।', 'https://www.who.int/news-room/fact-sheets/detail/salt-reduction'),
  ('burger', 'soft-drinks', 'avoid_together', 'A fatty meal with a sugary drink adds many calories and a quick sugar rise in one sitting.', 'চর্বিযুক্ত খাবারের সাথে মিষ্টি পানীয় এক বসায় অনেক ক্যালরি ও দ্রুত চিনি বাড়ায়।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('french-fries', 'soft-drinks', 'avoid_together', 'Fried starch with a sugary drink: calories and blood sugar both climb fast. Water is the better partner.', 'ভাজা শ্বেতসার আর মিষ্টি পানীয়: ক্যালরি ও রক্তের চিনি দুটোই দ্রুত বাড়ে। পানি ভালো সঙ্গী।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('biryani', 'soft-drinks', 'avoid_together', 'A rich rice meal with a sugary drink adds a lot of sugar on top of the starch; water or borhani-style drinks with less sugar are lighter.', 'ভারী ভাতের খাবারের সাথে মিষ্টি পানীয় শ্বেতসারের উপর অনেক চিনি যোগ করে; পানি বা কম চিনির পানীয় হালকা।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('fried-rice', 'soft-drinks', 'avoid_together', 'Oily rice with a sugary drink: choose water so the sugar does not stack on the starch.', 'তেলে ভাজা ভাতের সাথে মিষ্টি পানীয় নয়: পানি খান যাতে শ্বেতসারের উপর চিনি না জমে।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('shawarma', 'soft-drinks', 'avoid_together', 'A fatty, salty wrap with a sugary drink is a calorie-heavy combination; water is lighter.', 'চর্বি-লবণযুক্ত র‍্যাপের সাথে মিষ্টি পানীয় ক্যালরি-ভারী জুটি; পানি হালকা।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('mishti', 'soft-drinks', 'avoid_together', 'Sweets with a sugary drink double up on added sugar.', 'মিষ্টির সাথে মিষ্টি পানীয় যোগ চিনি দ্বিগুণ করে।', 'https://www.diabetes.org.uk/sugar-and-diabetes'),
  ('french-fries', 'mayonnaise', 'avoid_together', 'Fried food dipped in a fatty sauce stacks fat and calories: choose one or use a small amount.', 'ভাজার সাথে চর্বিযুক্ত সস চর্বি ও ক্যালরি জমায়: একটি বেছে নিন বা অল্প নিন।', NULL),
  ('white-rice', 'potato', 'avoid_together', 'Two starches on one plate raise the carbohydrate load; balance rice with vegetables and protein instead.', 'এক থালায় দুই শ্বেতসার শর্করার ভার বাড়ায়; ভাতের সাথে সবজি ও প্রোটিন রাখুন।', 'https://www.nhs.uk/conditions/type-2-diabetes/food-and-keeping-active/'),
  ('energy-drink', 'coffee', 'avoid_together', 'Caffeine from both adds up quickly: it can cause a racing heart, shakiness and poor sleep.', 'দুটোর ক্যাফেইন দ্রুত জমে: হৃদস্পন্দন বাড়া, কাঁপুনি ও ঘুমের সমস্যা হতে পারে।', NULL),
  ('energy-drink', 'alcohol', 'avoid_together', 'A stimulant can hide how drunk you feel, so people drink more than they intend: do not mix them.', 'উদ্দীপক পানীয় মাতাল ভাব ঢেকে রাখে, তাই মানুষ ইচ্ছার চেয়ে বেশি পান করে: মেশাবেন না।', NULL)
) AS pair (first_slug, second_slug, relation, en, bn, source_url)
JOIN foods first ON first.slug = pair.first_slug
JOIN foods second ON second.slug = pair.second_slug
ON CONFLICT (first_food_id, second_food_id, relation) DO NOTHING;
