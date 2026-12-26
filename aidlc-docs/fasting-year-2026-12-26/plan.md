# Fasting all year, by school of law, anywhere: requirements and plan (2026-12-26)

Depth: feature, one page. Status: every ★ accepted 2026-12-26, except that **the Shia (Jafari) option is left out** on the owner's word: four Sunni schools. Steps A, B and C built. It extends step 2 of `ramadan-2026-12-26/`.

Owner's request: sehri and iftar the whole year, by madhab; the sunnah fasts (Monday, Thursday, Ayyam al-Bid, Muharram, Arafah and so on); times for
other countries; all of it from data, not fixed in code.

## What a person gets
1. Sehri and iftar for **any day of the year**, not only Ramadan, for the place they chose.
2. A **fasting calendar**: the coming sunnah fasts with date, weekday and Hijri date, each with a one-line reason and its source. The person ticks the
   ones they keep (for example Monday and Thursday); those days then show the fast's times and the count to iftar, as in Ramadan.
3. Days on which fasting is not allowed (both Eids, the days of Tashriq) are marked, and never offered.
4. **School of law** and, abroad, the **calculation method**: a sensible one is set by country and can be changed.
5. Any city: its own clock, summer time included.

## What was checked today
| Question | Finding |
|---|---|
| Is our own calculation good enough? | Against all 1920 official Bangladesh rows: sehri 0.4 to 3.8 min earlier than ours, iftar 0.1 to 3.0 min later. That is the Foundation's margin of care. With **4 minutes off sehri and 3 added to iftar** ours is never looser than the official table |
| Is the formula right elsewhere? | Two formulas compared for every day of 2027. Within 0.2 min in Dhaka, Makkah, Riyadh, New York, Toronto, Kuala Lumpur and Sydney; London and Oslo differ up to 2.2 min near the white nights, so the more exact one (NOAA) is used |
| Far north | An 18° dawn does not exist on 60 days a year in London and 122 in Oslo. A rule is needed there (middle or last seventh of the night); [adhan](https://raw.githubusercontent.com/batoulapps/adhan-js/master/METHODS.md) uses the seventh beyond 48° |
| Does the madhab change sehri or iftar? | Between Hanafi and the other Sunni schools the real difference is **Asr only** ([askimam](https://islamqa.org/hanafi/askimam/16270/1-is-it-correct-that-the-prayer-times-for-hanafi-shaafi-madaahib-differ-only-for-aasar-salaat/)), so sehri and iftar are the same. |
| What does change dawn? | The method. Fajr angle: Karachi and Muslim World League 18, Umm al-Qura 18.5, Egypt 19.5, North America (ISNA) 15, Singapore 20, France 12, Russia 16 |
| Which fasts? | Monday, Thursday, 13 to 15 of each lunar month, six of Shawwal, Arafah (not for pilgrims), Muharram, much of Sha'ban; forbidden: both Eids and the three days after Eid al-Adha; Friday alone is not allowed ([islamqa.info](https://islamqa.info/en/answers/21979)) |
| Hijri dates | The Umm al-Qura calendar plus one day gave the right start in Bangladesh for Rajab, Ramadan, Shawwal and Dhul Hijjah 1447. So it is a good **expectation**, never a certainty: the moon decides |

Not confirmed in any page read: how each school rules on the six of Shawwal, on 11 Muharram and on 15 Sha'ban
These stay hidden until a scholar has read them.

## Rules that do not bend
- An official table always wins. A calculated time says so beside it ("calculated, method: ..."), names method and place, and errs to the careful side.
  This replaces the sentence "never from our own sum" in the Ramadan requirements, for days and places without an official table only.
- No place chosen, no time. No GPS unless the person presses the button; the position is used in the browser to find the nearest city and is not sent or kept.
- The app does not give rulings. It names the source, and says where the schools differ only in reviewed text.
- **Doctor first stays**: a person whose profile says so sees that note before any voluntary fast, not only before Ramadan. Voluntary fasts are never
  pushed, scored or counted as a streak.
- Free for everyone, like Ramadan.

## Data (all of it editable in Admin)
- `places(id, country_code, name jsonb, latitude, longitude, timezone, population)`; the 64 districts become places and keep their official times.
- `time_methods(slug, name, fajr_angle, sehri_care, iftar_care)` and `countries.time_method`; `CHECK` on the closed lists.
- `hijri_months(country_code, year, month, first_day, status expected|confirmed)`: seeded two years ahead, corrected in Admin after each moon.
  `fast_seasons` reads Ramadan's first day from it, so there is one place to correct.
- `fast_days(slug, kind weekly|lunar, weekday, month, first, last, stance sunnah|forbidden|disliked, name, reason, source_id, reviewed_on, active)`.
  A new kind of fast is a new row, no code.
- `profiles`: `place_id` (replaces `district`), `madhab`, `time_method` (null = the country's), and `profile_fasts(profile_id, fast_slug)`.

## API
- `GET /places?q=&country=&cursor=` · `GET /time-methods` · `GET /fast-days?lang=`
- `GET /fasting/calendar?place=&madhab=&method=&from=&days=` (at most 60 days): date, Hijri date, times, `official|calculated`, the fasts of that day.
- `GET /fasting` stays as it is for Ramadan. Admin: Hijri months, fast days, methods, each with an audit row.

## Built on 2026-12-26 (A and B, Bangladesh)
- Migrations 0071 and 0072: `time_methods`, `hijri_months` (35 months, 1448-04 to 1451-02), `fast_days` (11), `fast_day_notes`, `profiles.madhab`,
  `profile_fasts`. Districts stay districts until step C turns them into places.
- `support/sun.rs` (NOAA), `services/hijri.rs` (lunar date, correcting a month), `services/fast_calendar.rs` (fasts and times of a day, the next one).
- Page `/fasting`; Admin > Diet modes: first days of the lunar months, kinds of fast, notes of the schools.
- One place to correct the moon: the Ramadan season follows month 9, and has 29 days once Shawwal is confirmed so early.
- Six of Shawwal are "any six days", so the page announces no day for them.
- Left for later: reminders.

## Built on 2026-12-26 (C, the world)
- Migrations 0077 to 0079: `places` (64 districts and 32,059 cities from GeoNames `cities15000`, CC BY 4.0, 3,667 of them with a Bangla name),
  nine more methods, 210 countries with a method and a moon (`BD` or `SA`), the lunar months and Ramadan 1448 of Saudi Arabia (expected),
  `profiles.place` (was `district`), `profiles.time_method`, `profiles.night_rule`.
- `support/zone.rs` (crate `jiff` with its own zone table, so the read-only container needs none), `services/fast_place.rs` (times of a place).
  Times go out as moments with their offset; the page never uses the device's zone for a place.
- Bangladesh: official table first, then our own sum, no method to choose. Elsewhere: the country's method, or the one the person picks.
- On a night without a true first light suhoor ends by the middle of the night, the earlier and more careful rule. Beyond 48° the person may choose the
  last seventh instead (what Aladhan and adhan use), which then bounds suhoor on every night. The page says when a rule was used. Where the sun does not set or rise there is no time, and the page says to ask the mosque.
- "Find the nearest": position asked only on the press, compared in the browser with `GET /places/dots`; neither sent nor kept.
- Admin > Diet modes > Times in other countries: angle and minutes of care of a method, method and moon of a country. Audit rows for both.
- Only the angles named in "What was checked today" have a source. Which country goes by which method, the 18.2 of the Emirates, the minutes of care
  abroad (4, 3, 3) and whose moon a country follows are our own starting values, to be corrected in Admin.

## Steps
| # | Step | Waits for |
|---|---|---|
| A | Exact sun formula, time zones, methods, places for Bangladesh; every day of the year | answers |
| B | Hijri months, fast days, the calendar page, the person's own choice, doctor-first note | A |
| C | The world: cities, method by country, far north, "nearest city" button | A, permission to download the city list |
| D | A scholar reads the texts on the schools; a doctor reads the health lines | people |

Ramadan step 3 (food for sehri and iftar) is due 20 January and serves these fasts too.

## New parts
- One Rust crate for time zones (`chrono-tz` or `jiff`), because summer time cannot be guessed.
- City list: GeoNames `cities15000` (CC BY 4.0, about 25,000 places, needs a credit line). Names are mostly English; Bangla where the list has it.

## Tests
- All 1920 official rows: the calculated sehri is never later and the iftar never earlier than the official one.
- Two formulas agree within a minute for 12 cities on every day of a year; summer-time change days in London, New York and Sydney.
- Oslo in June gives a time and says which rule made it; both Eids and Tashriq never offered; a Monday that is Eid is not offered.
- A corrected month moves every lunar fast; Monday and Thursday stay.
- Browser: 375, 768, 1440; light, dark; bn, en.

## Compared with published times (2026-12-26)
Aladhan's times for 12 cities on 9 February and three of them on 21 June 2027 (London, Makkah, Dubai, Kuala Lumpur, Singapore, Karachi, Cairo, Istanbul,
Sydney, Paris, Oslo, New York), same method: ours differ only by the minutes of care, within a minute. Two known differences: Dubai adds 3 minutes to
sunset itself, and London in June is told by the last seventh there and by the middle of the night here.
