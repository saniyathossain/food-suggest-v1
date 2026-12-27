-- Dishes that belong to an account, a dish as a meal, and what a spoon, a cup or a piece weighs (aidlc-docs/kitchen-and-reminders-2026-12-27).

-- `client_key` is the client's own name for the dish: one that is sent twice is one dish
CREATE TABLE dishes (
  id         serial PRIMARY KEY,
  user_id    integer NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  client_key varchar(64) NOT NULL,
  name       varchar(80) NOT NULL DEFAULT '',
  servings   smallint NOT NULL CHECK (servings BETWEEN 1 AND 30),
  method     varchar(2000) NOT NULL DEFAULT '',
  -- [{food, form, grams}]
  parts      jsonb NOT NULL,
  -- seconds since 1970
  changed_at bigint NOT NULL,
  UNIQUE (user_id, client_key)
);

-- A dish that was eaten, with its parts as they were that day: changing the dish or our recipe later changes no day that is past.
CREATE TABLE meal_dishes (
  id         serial PRIMARY KEY,
  profile_id integer NOT NULL REFERENCES profiles (id) ON DELETE CASCADE,
  recipe_id  integer REFERENCES recipes (id) ON DELETE SET NULL,
  name       jsonb NOT NULL,
  servings   smallint NOT NULL CHECK (servings BETWEEN 1 AND 30),
  parts      jsonb NOT NULL,
  -- how many servings
  eaten      real NOT NULL CHECK (eaten BETWEEN 0.25 AND 10),
  eaten_on   varchar(10) NOT NULL CHECK (eaten_on ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  meal       text NOT NULL CHECK (meal IN ('sehri', 'breakfast', 'lunch', 'snack', 'iftar', 'dinner')),
  client_key varchar(64),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (profile_id, client_key)
);
CREATE INDEX meal_dishes_day_idx ON meal_dishes (profile_id, eaten_on);
CREATE INDEX meal_dishes_recipe_idx ON meal_dishes (recipe_id);

-- Shown to nobody until somebody who knows has checked the row (`checked_on`).
CREATE TABLE food_measures (
  id         serial PRIMARY KEY,
  food_id    integer NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
  -- the form it holds for: a cup of raw rice and a cup of cooked rice are two weights
  form       varchar(60) NOT NULL,
  measure    text NOT NULL CHECK (measure IN ('tea', 'table', 'cup', 'piece')),
  grams      smallint NOT NULL CHECK (grams BETWEEN 1 AND 2000),
  checked_by integer REFERENCES users (id) ON DELETE SET NULL,
  -- YYYY-MM-DD
  checked_on varchar(10),
  UNIQUE (food_id, form, measure)
);

ALTER TABLE tier_features DROP CONSTRAINT tier_features_feature_check;
ALTER TABLE tier_features ADD CONSTRAINT tier_features_feature_check CHECK (feature IN (
  'profiles', 'conditions', 'suggestions', 'meal_alternatives', 'diet_modes', 'medicines', 'history', 'reports',
  'meal_log', 'charts_pack', 'weekly_report', 'family_sharing', 'data_export', 'spotlight', 'treat_day', 'dishes'
));
INSERT INTO tier_features (tier_id, feature, value) SELECT id, 'dishes', CASE WHEN slug = 'free' THEN 5 ELSE -1 END FROM tiers
ON CONFLICT (tier_id, feature) DO NOTHING;
