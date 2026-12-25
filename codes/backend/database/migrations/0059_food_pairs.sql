-- Food combinations 2026-12-04: which foods go well together, and which are better not eaten together or at the same time.
-- A pair is stored once per relation, in a fixed order (first_food_id < second_food_id), so (a, b) and (b, a) cannot both exist.
-- `relation` is the closed list `PairKind` (app/enums): the CHECK below holds the same four words as the Rust enum and the generated
-- TypeScript union. Reasons are general nutrition facts in both languages; nothing here is a dose or a treatment.
CREATE TABLE food_pairs (
  id            serial PRIMARY KEY,
  first_food_id integer NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
  second_food_id integer NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
  relation      text NOT NULL CHECK (relation IN ('pairs_well', 'boosts_absorption', 'avoid_together', 'keep_apart')),
  reason        jsonb NOT NULL DEFAULT '{}'::jsonb,
  source_id     integer REFERENCES sources (id) ON DELETE SET NULL,
  active        boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  CHECK (first_food_id < second_food_id),
  UNIQUE (first_food_id, second_food_id, relation)
);
CREATE INDEX food_pairs_first_idx ON food_pairs (first_food_id);
CREATE INDEX food_pairs_second_idx ON food_pairs (second_food_id);
CREATE INDEX food_pairs_relation_idx ON food_pairs (relation) WHERE active;
CREATE INDEX food_pairs_source_idx ON food_pairs (source_id);
CREATE TRIGGER food_pairs_updated_at BEFORE UPDATE ON food_pairs FOR EACH ROW EXECUTE FUNCTION set_updated_at();
