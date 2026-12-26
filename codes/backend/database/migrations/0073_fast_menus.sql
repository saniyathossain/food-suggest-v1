-- Ramadan pack, step 3 (aidlc-docs/ramadan-2026-12-26): what to eat at sehri, iftar and dinner. Ten menus that come round three times.
-- Each part of a meal is a list in order of preference: a person gets the first dish that suits all their conditions and allergies.

-- a pinch that can be cut (salt, chilli): "go easy" on it is a tip on the dish, not a reason to leave the dish out
ALTER TABLE recipe_foods ADD COLUMN seasoning boolean NOT NULL DEFAULT false;

CREATE TABLE diet_mode_dishes (
  id        serial PRIMARY KEY,
  slot_id   integer NOT NULL REFERENCES diet_mode_slots (id) ON DELETE CASCADE,
  -- which of the menus; fast number n uses menu (n - 1) % count + 1
  set_no    smallint NOT NULL CHECK (set_no BETWEEN 1 AND 30),
  part      text NOT NULL CHECK (part IN ('opener', 'drink', 'staple', 'protein', 'side', 'fruit')),
  food_id   integer REFERENCES foods (id) ON DELETE CASCADE,
  recipe_id integer REFERENCES recipes (id) ON DELETE CASCADE,
  -- 0 = the usual dish, then what takes its place
  sort      smallint NOT NULL DEFAULT 0,
  CHECK (num_nonnulls(food_id, recipe_id) = 1),
  UNIQUE NULLS NOT DISTINCT (slot_id, set_no, part, food_id, recipe_id)
);

-- fried and sweet iftar: now and then, a little, each with a swap
CREATE TABLE diet_mode_treats (
  id             serial PRIMARY KEY,
  mode_id        integer NOT NULL REFERENCES diet_modes (id) ON DELETE CASCADE,
  food_id        integer NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
  -- also judged by the rules of this food (jilapi has few of its own, sweets have them)
  judged_as      integer REFERENCES foods (id) ON DELETE SET NULL,
  swap_food_id   integer REFERENCES foods (id) ON DELETE CASCADE,
  swap_recipe_id integer REFERENCES recipes (id) ON DELETE CASCADE,
  -- {en, bn}
  note           jsonb NOT NULL,
  sort           smallint NOT NULL DEFAULT 0,
  CHECK (num_nonnulls(swap_food_id, swap_recipe_id) = 1),
  UNIQUE (mode_id, food_id)
);
