-- Plain wording for seeded content (2026-12-25, owner's request): no promises of a result ("fewer attacks", "keeps energy
-- steady", "helps prevent"), no slogans, no superlatives. Advice, amounts and safety words stay as they were.
-- Matches whole values only, so text an editor has changed is left alone. Idempotent. Run by migration 0063 and, last, by the seeder.
DO $$
DECLARE
  pairs text[][];
  pair text[];
BEGIN
  pairs := ARRAY[
    ['Unload the liver: cut sugar, fried food and fatty meat; move daily; lose 7–10% weight if overweight.',
     'Cut down on sugar, fried food and fatty meat, and move every day. If you are overweight, losing 7–10% of your weight, slowly, is the usual advice.'],
    ['লিভারের বোঝা কমান: চিনি, ভাজাপোড়া ও চর্বিযুক্ত মাংস কমান; প্রতিদিন নড়াচড়া; বাড়তি ওজন ৭–১০% কমান।',
     'চিনি, ভাজাপোড়া ও চর্বিযুক্ত মাংস কমান, প্রতিদিন হাঁটাচলা করুন। ওজন বেশি হলে ধীরে ধীরে ৭–১০% কমানোর পরামর্শ দেওয়া হয়।'],
    ['Steady blood sugar: smaller rice portions, more fibre, no sugary drinks, regular meal times.',
     'Smaller portions of rice, more fibre, no sugary drinks, and meals at regular times. Keep taking your medicine as your doctor told you.'],
    ['রক্তে শর্করা স্থির রাখুন: ভাত কম, আঁশ বেশি, চিনিযুক্ত পানীয় নয়, নিয়মিত সময়ে খাবার।',
     'ভাত একটু কম, আঁশ বেশি, চিনিযুক্ত পানীয় নয়, আর নিয়মিত সময়ে খাবার। ওষুধ ডাক্তার যেভাবে বলেছেন সেভাবেই খান।'],
    ['Calm airways: skip known triggers, eat colourful produce, keep dinner light.',
     'Stay away from the things that set off your asthma, eat plenty of vegetables and fruit, and keep dinner light. Keep your reliever inhaler with you.'],
    ['শ্বাসনালী শান্ত রাখুন: ট্রিগার এড়িয়ে চলুন, রঙিন শাকসবজি-ফল খান, রাতের খাবার হালকা রাখুন।',
     'যা থেকে আপনার শ্বাসকষ্ট শুরু হয় তা এড়িয়ে চলুন, শাকসবজি ও ফল খান, রাতের খাবার হালকা রাখুন। রিলিভার ইনহেলার সঙ্গে রাখুন।'],
    ['Fewer attacks: never skip meals, drink water, find and avoid your food triggers.',
     'Never skip meals, drink enough water, and notice which foods bring on your headaches so you can avoid them.'],
    ['আক্রমণ কমান: কোনো বেলা না খেয়ে থাকবেন না, পানি পান করুন, নিজের খাবারের ট্রিগার চিনে এড়িয়ে চলুন।',
     'কোনো বেলা না খেয়ে থাকবেন না, যথেষ্ট পানি পান করুন, আর কোন খাবারে আপনার মাথাব্যথা শুরু হয় খেয়াল করে তা এড়িয়ে চলুন।'],
    ['Sleep better: no caffeine after 2 pm, an early light dinner, a calm wind-down routine.',
     'No caffeine after 2 pm, a light dinner eaten early, and a quiet hour before bed. See a doctor if poor sleep goes on.'],
    ['ভালো ঘুম: দুপুর ২টার পর ক্যাফেইন নয়, আগেভাগে হালকা রাতের খাবার, শান্ত প্রস্তুতি।',
     'দুপুর ২টার পর ক্যাফেইন নয়, রাতে আগেভাগে হালকা খাবার, আর ঘুমের আগে এক ঘণ্টা শান্ত সময়। ঘুমের সমস্যা চলতে থাকলে ডাক্তার দেখান।'],
    ['Help your medicine work: take it on an empty stomach, keep calcium, iron and soy apart, cook your cabbage.',
     'Take your thyroid tablet on an empty stomach, and keep calcium, iron and soy well apart from it. Eat cabbage cooked, not raw.'],
    ['ওষুধ কাজ করতে দিন: খালি পেটে খান, ক্যালসিয়াম, আয়রন ও সয়া দূরে রাখুন, বাঁধাকপি রান্না করে খান।',
     'থাইরয়েডের ট্যাবলেট খালি পেটে খান, ক্যালসিয়াম, আয়রন ও সয়া তার থেকে বেশ ব্যবধানে রাখুন। বাঁধাকপি রান্না করে খান।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE conditions SET summary = replace(summary::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(summary::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['Start the day hydrated.',
     'You have gone all night without a drink.'],
    ['দিনের শুরু হোক পানি দিয়ে।',
     'সারা রাত পানি খাওয়া হয়নি।'],
    ['Breaks the overnight fast and keeps energy steady.',
     'You have not eaten since dinner.'],
    ['সারা রাতের উপবাস ভাঙে, শক্তি স্থির রাখে।',
     'রাতের খাবারের পর আর কিছু খাওয়া হয়নি।'],
    ['Regular timing matches your medicine and keeps sugar steady.',
     'Regular times fit with your medicine and make big ups and downs in sugar less likely.'],
    ['নিয়মিত সময় ওষুধের সঙ্গে মিলে শর্করা স্থির রাখে।',
     'নিয়মিত সময় ওষুধের সঙ্গে মেলে, শর্করার বড় ওঠানামার সম্ভাবনাও কমে।'],
    ['Skipping leads to sugar swings and overeating later.',
     'Skipping it can make your sugar go up and down and leave you overeating later.'],
    ['বাদ দিলে শর্করা ওঠানামা করে, পরে বেশি খাওয়া হয়।',
     'বাদ দিলে শর্করা ওঠানামা করতে পারে, পরে বেশি খাওয়াও হয়ে যায়।'],
    ['Low blood sugar from fasting is a top trigger.',
     'Going without food is a common trigger.'],
    ['না খেয়ে থাকায় শর্করা কমে যাওয়া প্রধান ট্রিগার।',
     'না খেয়ে থাকা মাথাব্যথার একটি পরিচিত কারণ।'],
    ['Gives the liver an overnight break.',
     'Late snacks add calories you may not need.'],
    ['রাতে লিভারকে বিশ্রাম দেয়।',
     'রাতের নাস্তায় বাড়তি ক্যালরি জমে, যা হয়তো দরকার নেই।'],
    ['Late heavy meals disturb sleep and digestion.',
     'A heavy meal late at night can disturb sleep and digestion.'],
    ['রাতে ভারী খাবার ঘুম ও হজমে ব্যাঘাত ঘটায়।',
     'বেশি রাতে ভারী খাবার খেলে ঘুম ও হজমে ব্যাঘাত হতে পারে।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE timing_rules SET detail = replace(detail::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(detail::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['Helps a slow metabolism and mood.',
     'Regular movement can help with weight and with how you feel.'],
    ['ধীর বিপাক ও মনমেজাজে সাহায্য করে।',
     'নিয়মিত হাঁটাচলা ওজন ও মনমেজাজে সাহায্য করতে পারে।'],
    ['Weekends too — within 30 minutes.',
     'Weekends too, within 30 minutes.'],
    ['ছুটির দিনেও — ৩০ মিনিটের মধ্যে।',
     'ছুটির দিনেও, ৩০ মিনিটের মধ্যে।'],
    ['Brisk walking, 5 days a week — 150 minutes in total.',
     'Brisk walking, 5 days a week. That makes 150 minutes in total.'],
    ['জোরে হাঁটা, সপ্তাহে ৫ দিন — মোট ১৫০ মিনিট।',
     'জোরে হাঁটা, সপ্তাহে ৫ দিন। সব মিলিয়ে ১৫০ মিনিট।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE habits SET detail = replace(detail::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(detail::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['A small handful of walnuts — good fats.',
     'A small handful of walnuts. The fat in them is mostly unsaturated.'],
    ['এক মুঠো আখরোট — ভালো চর্বি।',
     'অল্প এক মুঠো আখরোট। এর চর্বির বেশিরভাগই অসম্পৃক্ত।'],
    ['Black, unsweetened coffee (2–3 cups a day) is linked to less liver scarring — if your doctor agrees.',
     'Black, unsweetened coffee (2–3 cups a day) is linked to less liver scarring. Ask your doctor whether it suits you.'],
    ['চিনি ছাড়া কালো কফি (দিনে ২–৩ কাপ) লিভারের ক্ষত কমার সঙ্গে যুক্ত — চিকিৎসক অনুমতি দিলে।',
     'চিনি ছাড়া কালো কফি (দিনে ২–৩ কাপ) লিভারের ক্ষত কম থাকার সঙ্গে যুক্ত। আপনার জন্য ঠিক কি না, চিকিৎসককে জিজ্ঞেস করুন।'],
    ['Deep-fried in reused oil — hard on the liver.',
     'Deep-fried, often in oil used many times. Hard on the liver.'],
    ['বারবার ব্যবহৃত তেলে ভাজা — লিভারের জন্য ক্ষতিকর।',
     'ডুবো তেলে ভাজা, অনেক সময় বারবার ব্যবহৃত তেলে। লিভারের জন্য ক্ষতিকর।'],
    ['Directly damages liver cells — stop completely.',
     'It damages liver cells directly. Stop completely.'],
    ['সরাসরি লিভারের কোষ নষ্ট করে — পুরোপুরি বাদ দিন।',
     'সরাসরি লিভারের কোষ নষ্ট করে। পুরোপুরি বাদ দিন।'],
    ['Flour, oil and salt — raises sugar and weight.',
     'Mostly flour, oil and salt. It raises blood sugar and adds weight.'],
    ['ময়দা, তেল ও লবণ — শর্করা ও ওজন দুটোই বাড়ায়।',
     'মূলত ময়দা, তেল ও লবণ। শর্করা ও ওজন দুটোই বাড়ায়।'],
    ['Leafy greens — fill half the plate with vegetables.',
     'Leafy greens. Fill half the plate with vegetables.'],
    ['শাক — প্লেটের অর্ধেক সবজি দিয়ে ভরুন।',
     'শাক। প্লেটের অর্ধেক সবজি দিয়ে ভরুন।'],
    ['Liquid sugar — the fastest spike.',
     'Sugar in a drink raises blood sugar very quickly.'],
    ['তরল চিনি — সবচেয়ে দ্রুত শর্করা বাড়ায়।',
     'পানীয়ের চিনি খুব দ্রুত রক্তে শর্করা বাড়ায়।'],
    ['Low sugar, high fibre — the best fruit choice.',
     'Low in sugar and high in fibre, so a good fruit to pick.'],
    ['কম চিনি, বেশি আঁশ — সেরা ফল।',
     'চিনি কম, আঁশ বেশি, তাই বেছে নেওয়ার মতো ফল।'],
    ['Plain yogurt — protein and probiotics.',
     'Plain yogurt gives you protein without added sugar.'],
    ['টক দই — প্রোটিন ও প্রোবায়োটিক।',
     'টক দইয়ে প্রোটিন আছে, বাড়তি চিনি নেই।'],
    ['Shellfish allergy can set off attacks — avoid fully if you react.',
     'A shellfish allergy can set off an attack. Avoid it fully if you react.'],
    ['চিংড়িতে অ্যালার্জি থাকলে শ্বাসকষ্ট হতে পারে — প্রতিক্রিয়া হলে পুরোপুরি বাদ দিন।',
     'চিংড়িতে অ্যালার্জি থাকলে শ্বাসকষ্ট হতে পারে। প্রতিক্রিয়া হলে পুরোপুরি বাদ দিন।'],
    ['Tea has caffeine — last cup before 2 pm.',
     'Tea has caffeine. Have the last cup before 2 pm.'],
    ['চায়ে ক্যাফেইন আছে — শেষ কাপ দুপুর ২টার আগে।',
     'চায়ে ক্যাফেইন আছে। শেষ কাপ দুপুর ২টার আগে খান।'],
    ['Trans fat — the worst fat for the liver.',
     'High in trans fat. Best left out altogether.'],
    ['ট্রান্স ফ্যাট — লিভারের জন্য সবচেয়ে খারাপ চর্বি।',
     'ট্রান্স ফ্যাট বেশি। পুরোপুরি বাদ দেওয়াই ভালো।'],
    ['Magnesium helps prevent attacks.',
     'A source of magnesium, which may help some people with migraine.'],
    ['ম্যাগনেসিয়াম আক্রমণ প্রতিরোধে সহায়ক।',
     'ম্যাগনেসিয়াম আছে, যা মাইগ্রেনে কারও কারও উপকারে আসতে পারে।'],
    ['Riboflavin (vitamin B2) helps prevent migraine.',
     'A source of riboflavin (vitamin B2), which may help some people with migraine.'],
    ['রিবোফ্লাভিন (ভিটামিন বি২) মাইগ্রেন প্রতিরোধে সাহায্য করে।',
     'রিবোফ্লাভিন (ভিটামিন বি২) আছে, যা মাইগ্রেনে কারও কারও উপকারে আসতে পারে।'],
    ['Omega-3 fats help calm inflammation.',
     'A source of omega-3 fats, which may help lower inflammation.'],
    ['ওমেগা-৩ ফ্যাট প্রদাহ কমাতে সাহায্য করে।',
     'ওমেগা-৩ ফ্যাট আছে, যা প্রদাহ কমাতে সাহায্য করতে পারে।'],
    ['Omega-3 helps lower liver fat.',
     'A source of omega-3, which may help lower liver fat.'],
    ['ওমেগা-৩ লিভারের চর্বি কমাতে সাহায্য করে।',
     'ওমেগা-৩ আছে, যা লিভারের চর্বি কমাতে সাহায্য করতে পারে।'],
    ['Anti-inflammatory; warm ginger tea soothes the throat.',
     'Warm ginger tea can feel good on the throat. It does not replace your inhaler.'],
    ['প্রদাহরোধী; আদা চা গলায় আরাম দেয়।',
     'গরম আদা চা গলায় আরাম দিতে পারে। এটি ইনহেলারের বিকল্প নয়।'],
    ['Helps the kidneys clear excess sugar.',
     'Water has no sugar. Drink it in place of sweet drinks.'],
    ['অতিরিক্ত শর্করা বের করতে কিডনিকে সাহায্য করে।',
     'পানিতে চিনি নেই। মিষ্টি পানীয়ের বদলে পানি খান।'],
    ['Oatmeal is a top source of soluble fibre, which helps lower LDL.',
     'Oatmeal is a good source of soluble fibre, which helps lower LDL.'],
    ['ওটমিল দ্রবণীয় আঁশের একটি সেরা উৎস, যা LDL কমাতে সাহায্য করে।',
     'ওটমিল দ্রবণীয় আঁশের ভালো উৎস, যা LDL কমাতে সাহায্য করে।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE food_rules SET reason = replace(reason::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(reason::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['Older adults are more prone to low sugar — keep a small snack and glucose handy.',
     'Low sugar is more common in older adults. Keep a small snack and glucose close by.'],
    ['বয়স্কদের শর্করা কমে যাওয়ার ঝুঁকি বেশি — হাতের কাছে ছোট নাস্তা ও গ্লুকোজ রাখুন।',
     'বয়স্কদের শর্করা কমে যাওয়ার ঝুঁকি বেশি। হাতের কাছে ছোট নাস্তা ও গ্লুকোজ রাখুন।'],
    ['Planning a pregnancy? The thyroid dose often changes — tell your doctor early.',
     'Planning a pregnancy? The thyroid dose often changes, so tell your doctor early.'],
    ['গর্ভধারণের পরিকল্পনা করছেন? থাইরয়েডের ডোজ প্রায়ই বদলায় — আগেভাগে চিকিৎসককে জানান।',
     'গর্ভধারণের কথা ভাবছেন? থাইরয়েডের ডোজ প্রায়ই বদলায়, তাই আগেভাগে চিকিৎসককে জানান।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE audience_notes SET text = replace(text::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(text::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['The family, every condition, diet modes and medicines with conflict checks.',
     'For the family: every condition, Ramadan and 16:8 eating, and medicine checks.'],
    ['পরিবার, সব রোগ, খাওয়ার ধরন আর ওষুধের দ্বন্দ্ব যাচাই।',
     'পরিবারের জন্য: সব রোগ, রমজান ও ১৬:৮ খাওয়ার ধরন, আর ওষুধ যাচাই।'],
    ['Everything, with history over time and reports.',
     'Everything in Plus, with your history and reports.'],
    ['সবকিছু, সঙ্গে সময়ের সঙ্গে ইতিহাস ও রিপোর্ট।',
     'প্লাসের সবকিছু, সঙ্গে আপনার ইতিহাস ও রিপোর্ট।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE tiers SET summary = replace(summary::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(summary::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  pairs := ARRAY[
    ['If you have diabetes or are watching your blood sugar, you may have heard doctors and dietitians talk about the glycemic index. It is a useful idea, but it is easy to misread. This short guide explains what the numbers mean and how to use them at the dinner table.',
     'If you have diabetes or are watching your blood sugar, you may have heard doctors and dietitians talk about the glycemic index. It is a useful idea, but it is easy to misread.'],
    ['আপনার যদি ডায়াবেটিস থাকে বা রক্তে চিনির দিকে খেয়াল রাখেন, তাহলে ডাক্তার বা পুষ্টিবিদের মুখে গ্লাইসেমিক ইনডেক্সের কথা হয়তো শুনেছেন। ধারণাটা কাজের, তবে ভুল বোঝাও সহজ। এই ছোট লেখায় সংখ্যাগুলোর মানে আর খাবার টেবিলে সেগুলো কীভাবে কাজে লাগাবেন, তা বলা হলো।',
     'আপনার যদি ডায়াবেটিস থাকে বা রক্তে চিনির দিকে খেয়াল রাখেন, তাহলে ডাক্তার বা পুষ্টিবিদের মুখে গ্লাইসেমিক ইনডেক্সের কথা হয়তো শুনেছেন। ধারণাটা কাজের, তবে ভুল বোঝাও সহজ।'],
    ['None of this means fried food is banned. It means the cooking method is one of the easiest things to change, without giving up the foods you enjoy.',
     'You can still eat fried food now and then. Changing how you cook lets you keep the foods you enjoy with less oil.'],
    ['এর মানে এই নয় যে ভাজা খাবার একেবারে নিষেধ। মানে হলো, রান্নার ধরন বদলানো সবচেয়ে সহজ কাজগুলোর একটি, আর এতে পছন্দের খাবার ছাড়তেও হয় না।',
     'মাঝে মাঝে ভাজা খাবার খাওয়াই যায়। রান্নার ধরন বদলালে পছন্দের খাবার রেখেই তেল কমানো যায়।']
  ];
  FOREACH pair SLICE 1 IN ARRAY pairs LOOP
    UPDATE posts SET body = replace(body::text, '"' || pair[1] || '"', '"' || pair[2] || '"')::jsonb WHERE strpos(body::text, '"' || pair[1] || '"') > 0;
  END LOOP;

  -- an article must not open by repeating its own summary, which the page already shows above it
  UPDATE posts SET body = jsonb_build_object('en', (body->'en') - 0, 'bn', (body->'bn') - 0)
    WHERE body->'en'->>0 = excerpt->>'en' AND body->'bn'->>0 = excerpt->>'bn';
END $$;
