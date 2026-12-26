-- Fasting all year (aidlc-docs/fasting-year-2026-12-26, steps A and B): lunar months, the days people fast on, and how times are worked
-- out where no official table exists. All of it is data: a new kind of fast or a corrected moon is a row.

-- how a day's times are worked out from the sun; the care minutes keep them on the safe side
CREATE TABLE time_methods (
  slug       varchar(40) PRIMARY KEY CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  -- {en, bn}
  name       jsonb NOT NULL,
  -- degrees the sun is below the horizon at first light
  fajr_angle double precision NOT NULL CHECK (fajr_angle BETWEEN 10 AND 20),
  -- minutes taken off the end of sehri, and added to Fajr and to iftar
  sehri_care smallint NOT NULL CHECK (sehri_care BETWEEN 0 AND 15),
  fajr_care  smallint NOT NULL CHECK (fajr_care BETWEEN 0 AND 15),
  iftar_care smallint NOT NULL CHECK (iftar_care BETWEEN 0 AND 15)
);

ALTER TABLE countries ADD COLUMN time_method varchar(40) REFERENCES time_methods (slug) ON DELETE SET NULL;

-- the first day of each lunar month in a country: expected until the moon is seen
CREATE TABLE hijri_months (
  id           serial PRIMARY KEY,
  country_code varchar(2) NOT NULL,
  year         smallint NOT NULL CHECK (year BETWEEN 1400 AND 1600),
  month        smallint NOT NULL CHECK (month BETWEEN 1 AND 12),
  first_day    varchar(10) NOT NULL CHECK (first_day ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  status       text NOT NULL DEFAULT 'expected' CHECK (status IN ('expected', 'confirmed')),
  UNIQUE (country_code, year, month)
);

CREATE TABLE fast_days (
  slug      varchar(40) PRIMARY KEY CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  kind      text NOT NULL CHECK (kind IN ('weekly', 'lunar')),
  -- weekly: 0 Sunday to 6 Saturday
  weekday   smallint CHECK (weekday BETWEEN 0 AND 6),
  -- lunar: NULL = every month
  month     smallint CHECK (month BETWEEN 1 AND 12),
  first     smallint CHECK (first BETWEEN 1 AND 30),
  last      smallint CHECK (last BETWEEN 1 AND 30),
  -- any so many of these days; NULL = each of them
  pick      smallint CHECK (pick BETWEEN 1 AND 30),
  stance    text NOT NULL CHECK (stance IN ('obligatory', 'sunnah', 'forbidden')),
  -- {en, bn}
  name      jsonb NOT NULL,
  reason    jsonb NOT NULL,
  source_id integer REFERENCES sources (id) ON DELETE SET NULL,
  active    boolean NOT NULL DEFAULT true,
  sort      integer NOT NULL DEFAULT 0,
  CHECK ((kind = 'weekly' AND weekday IS NOT NULL AND month IS NULL AND first IS NULL AND last IS NULL AND pick IS NULL)
      OR (kind = 'lunar' AND weekday IS NULL AND first IS NOT NULL AND last IS NOT NULL AND first <= last))
);

-- what a school of law says about a fast. Hidden until a scholar has read it, and it says who that was.
CREATE TABLE fast_day_notes (
  fast_slug   varchar(40) NOT NULL REFERENCES fast_days (slug) ON DELETE CASCADE,
  madhab      text NOT NULL CHECK (madhab IN ('hanafi', 'shafii', 'maliki', 'hanbali')),
  note        jsonb NOT NULL,
  active      boolean NOT NULL DEFAULT false,
  reviewed_by varchar(120),
  reviewed_on varchar(10) CHECK (reviewed_on IS NULL OR reviewed_on ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  PRIMARY KEY (fast_slug, madhab),
  CHECK (NOT active OR (reviewed_by IS NOT NULL AND reviewed_on IS NOT NULL))
);

-- NULL = not said
ALTER TABLE profiles ADD COLUMN madhab text CHECK (madhab IN ('hanafi', 'shafii', 'maliki', 'hanbali'));

-- the voluntary fasts a person keeps
CREATE TABLE profile_fasts (
  profile_id integer NOT NULL REFERENCES profiles (id) ON DELETE CASCADE,
  fast_slug  varchar(40) NOT NULL REFERENCES fast_days (slug) ON DELETE CASCADE,
  PRIMARY KEY (profile_id, fast_slug)
);
