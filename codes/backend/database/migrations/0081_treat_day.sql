-- Treat day (aidlc-docs/treat-day-2026-12-26): one meal a week for a favourite. What may be on the plate is decided by the food rules.

-- the favourites, in the order they are offered
CREATE TABLE treat_dishes (
  id               serial PRIMARY KEY,
  food_id          integer NOT NULL UNIQUE REFERENCES foods (id) ON DELETE CASCADE,
  -- also judged by the rules of this food (tehari has few of its own, biryani has them)
  judged_as        integer REFERENCES foods (id) ON DELETE SET NULL,
  -- a main dish leads at lunch and dinner, a snack or a sweet in the evening
  is_main          boolean NOT NULL DEFAULT false,
  -- what it usually holds besides what the catalogue says of the food: closed list, see enums::Allergen
  allergens        jsonb NOT NULL DEFAULT '[]',
  beside_recipe_id integer REFERENCES recipes (id) ON DELETE SET NULL,
  -- the lighter dish from the home kitchen
  swap_recipe_id   integer NOT NULL REFERENCES recipes (id) ON DELETE CASCADE,
  sort             smallint NOT NULL DEFAULT 0,
  active           boolean NOT NULL DEFAULT true
);

-- who is asked to see a doctor before turning it on; no medical text lives here
CREATE TABLE treat_ask_first (
  id    serial PRIMARY KEY,
  basis text NOT NULL CHECK (basis IN ('pregnancy', 'age_group', 'generic')),
  -- the enum value ("pregnant") or the medicine's generic slug
  key   text NOT NULL,
  UNIQUE (basis, key)
);

ALTER TABLE profiles
  -- 0 = Sunday ... 6 = Saturday; null = off
  ADD COLUMN treat_weekday smallint CHECK (treat_weekday BETWEEN 0 AND 6),
  ADD COLUMN treat_meal text NOT NULL DEFAULT 'lunch' CHECK (treat_meal IN ('lunch', 'evening', 'dinner')),
  -- the favourite they picked; null = the first one that suits them
  ADD COLUMN treat_food_id integer REFERENCES foods (id) ON DELETE SET NULL,
  -- they said they have asked their doctor
  ADD COLUMN treat_asked boolean NOT NULL DEFAULT false,
  -- this week's day moved: the ISO date it would have been, and the date it is; the week after it is as usual again
  ADD COLUMN treat_moved_from text,
  ADD COLUMN treat_moved_to text,
  ADD CHECK ((treat_moved_from IS NULL) = (treat_moved_to IS NULL));

ALTER TABLE tier_features DROP CONSTRAINT tier_features_feature_check;
ALTER TABLE tier_features ADD CONSTRAINT tier_features_feature_check CHECK (feature IN (
  'profiles', 'conditions', 'suggestions', 'meal_alternatives', 'diet_modes', 'medicines', 'history', 'reports',
  'meal_log', 'charts_pack', 'weekly_report', 'family_sharing', 'data_export', 'spotlight', 'treat_day'
));
