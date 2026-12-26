-- Fasting anywhere (aidlc-docs/fasting-year-2026-12-26, step C): a place is a district of Bangladesh or a city of the world, with its
-- own clock. An official table stays tied to its district; every other place is worked out from the sun by a method.
CREATE TABLE places (
  code         varchar(80) PRIMARY KEY CHECK (code ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  country_code varchar(2) NOT NULL,
  -- {en, bn}; bn may be missing
  name         jsonb NOT NULL,
  -- tells two places of one name apart: a state, or the big city nearby
  region       text,
  latitude     double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude    double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  -- IANA name; it knows summer time
  timezone     varchar(64) NOT NULL,
  population   integer NOT NULL DEFAULT 0 CHECK (population >= 0),
  -- every spelling a search should match, in small letters
  search       text NOT NULL
);
CREATE INDEX places_timezone_idx ON places (timezone);

INSERT INTO places (code, country_code, name, latitude, longitude, timezone, search)
SELECT code, country_code, name, latitude, longitude, 'Asia/Dhaka', lower(concat_ws(' ', name->>'en', name->>'bn', 'bangladesh', 'বাংলাদেশ'))
FROM districts;

-- a method made for one country is offered only there
ALTER TABLE time_methods ADD COLUMN only_in varchar(2);
UPDATE time_methods SET only_in = 'BD' WHERE slug = 'bangladesh';

-- whose lunar months a country goes by, until its own are known
ALTER TABLE countries ADD COLUMN moon varchar(2) NOT NULL DEFAULT 'SA';
UPDATE countries SET moon = 'BD' WHERE code = 'BD';

ALTER TABLE profiles DROP CONSTRAINT profiles_district_fkey;
ALTER TABLE profiles RENAME COLUMN district TO place;
ALTER TABLE profiles ALTER COLUMN place TYPE varchar(80);
ALTER TABLE profiles ADD CONSTRAINT profiles_place_fkey FOREIGN KEY (place) REFERENCES places (code) ON DELETE SET NULL;
ALTER TABLE profiles
  -- NULL = the country's own
  ADD COLUMN time_method varchar(40) REFERENCES time_methods (slug) ON DELETE SET NULL,
  -- where the sky never gets fully dark: NULL = the middle of the night, the careful one
  ADD COLUMN night_rule text CHECK (night_rule IN ('middle', 'seventh'));
