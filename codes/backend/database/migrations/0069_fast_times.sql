-- Ramadan pack, step 2 (aidlc-docs/ramadan-2026-12-26): the official sehri and iftar times of every district.
CREATE TABLE districts (
  code         varchar(40) PRIMARY KEY CHECK (code ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  country_code varchar(2) NOT NULL,
  division     text NOT NULL CHECK (division IN ('barishal', 'chattogram', 'dhaka', 'khulna', 'mymensingh', 'rajshahi', 'rangpur', 'sylhet')),
  -- {en, bn}
  name         jsonb NOT NULL,
  -- the district town, about: only to check an imported time against the sun, never to show a time
  latitude     double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude    double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  sort         integer NOT NULL DEFAULT 0
);

-- keyed by the calendar date and not by the number of the fast, so a first day moved by the moon changes one row of fast_seasons
CREATE TABLE fast_times (
  district_code varchar(40) NOT NULL REFERENCES districts (code) ON DELETE CASCADE,
  -- ISO date (YYYY-MM-DD); times are HH:MM on the local 24-hour clock
  day           varchar(10) NOT NULL CHECK (day ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  sehri_ends    varchar(5) NOT NULL CHECK (sehri_ends ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  fajr          varchar(5) NOT NULL CHECK (fajr ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  iftar         varchar(5) NOT NULL CHECK (iftar ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  PRIMARY KEY (district_code, day),
  CHECK (sehri_ends < fajr AND fajr < iftar)
);

ALTER TABLE fast_seasons
  -- who published the times, and the day they were last loaded
  ADD COLUMN source_id integer REFERENCES sources (id) ON DELETE SET NULL,
  ADD COLUMN times_on  varchar(10) CHECK (times_on IS NULL OR times_on ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$');

-- NULL = not chosen: no time is shown then
ALTER TABLE profiles ADD COLUMN district varchar(40) REFERENCES districts (code) ON DELETE SET NULL;
