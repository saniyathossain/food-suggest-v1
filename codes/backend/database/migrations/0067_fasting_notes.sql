-- Ramadan pack, step 1 (aidlc-docs/ramadan-2026-12-26): who should talk to a doctor before fasting.
-- A note is shown only while `active`. New notes start hidden and a medical reviewer makes them visible; until then the person sees
-- the mode's neutral line (`unsure_note`) instead of silence. What was live before stays live.
ALTER TABLE diet_modes
  -- {en, bn}: shown for a condition or caution without a visible note; NULL = this mode stays silent then
  ADD COLUMN unsure_note jsonb;

ALTER TABLE diet_mode_conditions
  ADD COLUMN active      boolean NOT NULL DEFAULT true,
  ADD COLUMN reviewed_by integer REFERENCES users (id) ON DELETE SET NULL,
  ADD COLUMN reviewed_on varchar(10) CHECK (reviewed_on IS NULL OR reviewed_on ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$');

-- things about a person, other than a condition, that change how a mode fits them
CREATE TABLE diet_mode_cautions (
  id          serial PRIMARY KEY,
  mode_id     integer NOT NULL REFERENCES diet_modes (id) ON DELETE CASCADE,
  basis       text NOT NULL CHECK (basis IN ('pregnancy', 'age_group', 'generic')),
  -- the enum value ('pregnant', 'teen') or the medicine's generic slug
  key         varchar(60) NOT NULL,
  title       jsonb NOT NULL,
  stance      text NOT NULL CHECK (stance IN ('suits', 'caution', 'doctor_first')),
  reason      jsonb NOT NULL,
  source_id   integer REFERENCES sources (id) ON DELETE SET NULL,
  active      boolean NOT NULL DEFAULT false,
  reviewed_by integer REFERENCES users (id) ON DELETE SET NULL,
  reviewed_on varchar(10) CHECK (reviewed_on IS NULL OR reviewed_on ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  UNIQUE (mode_id, basis, key)
);

-- when a fast is due; the first day moves with the moon, so it is a row and not code
CREATE TABLE fast_seasons (
  id           serial PRIMARY KEY,
  mode_id      integer NOT NULL REFERENCES diet_modes (id) ON DELETE CASCADE,
  country_code varchar(2) NOT NULL,
  hijri_year   smallint NOT NULL,
  -- ISO date (YYYY-MM-DD) of the first fast
  first_day    varchar(10) NOT NULL CHECK (first_day ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  days         smallint NOT NULL DEFAULT 30 CHECK (days BETWEEN 1 AND 30),
  status       text NOT NULL DEFAULT 'expected' CHECK (status IN ('expected', 'confirmed')),
  UNIQUE (mode_id, country_code, hijri_year)
);
