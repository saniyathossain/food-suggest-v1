-- "What shall I cook today?": a dish put together from rows (aidlc-docs/recipe-ideas-2026-12-27). The admin switches moods and patterns on and
-- off; foods, advice, seasons and prices are the catalogue's own.
CREATE TABLE moods (
  id     serial PRIMARY KEY,
  slug   varchar(40) NOT NULL UNIQUE,
  name   jsonb NOT NULL,
  lead   jsonb NOT NULL,
  -- a name of components/icons/names.tsx
  icon   varchar(40) NOT NULL,
  active boolean NOT NULL DEFAULT true,
  sort   integer NOT NULL DEFAULT 0
);

-- a food as the kitchen speaks of it, and how much of it one person gets
CREATE TABLE dish_foods (
  id      serial PRIMARY KEY,
  food_id integer NOT NULL UNIQUE REFERENCES foods (id) ON DELETE CASCADE,
  name    jsonb NOT NULL,
  grams   smallint NOT NULL CHECK (grams BETWEEN 1 AND 500),
  -- the form its figures are for; NULL = its usual one
  form    varchar(60),
  -- grams of that form out of one gram as it goes into the pot
  counted real NOT NULL DEFAULT 1 CHECK (counted BETWEEN 0.1 AND 10),
  -- what one piece weighs, for what is counted and not weighed (eggs, ruti)
  piece   smallint CHECK (piece IS NULL OR piece > 0)
);

CREATE TABLE dish_patterns (
  id           serial PRIMARY KEY,
  slug         varchar(60) NOT NULL UNIQUE,
  kind         text NOT NULL CHECK (kind IN ('main', 'side', 'breakfast', 'snack', 'drink')),
  -- {en, bn} with the places in braces: "{fish} curry with {vegetable}"
  title        jsonb NOT NULL,
  summary      jsonb NOT NULL,
  -- {mood: 1 to 5}
  moods        jsonb NOT NULL,
  -- [{key, foods: [slug], share}]
  slots        jsonb NOT NULL,
  -- [{food?, form?, item, amount, grams?, can_leave?}], for two people
  pantry       jsonb NOT NULL,
  steps        jsonb NOT NULL,
  tips         jsonb NOT NULL DEFAULT '[]',
  prep_minutes smallint NOT NULL CHECK (prep_minutes >= 0),
  cook_minutes smallint NOT NULL CHECK (cook_minutes >= 0),
  difficulty   text NOT NULL CHECK (difficulty IN ('easy', 'medium', 'hard')),
  active       boolean NOT NULL DEFAULT true,
  sort         integer NOT NULL DEFAULT 0
);
