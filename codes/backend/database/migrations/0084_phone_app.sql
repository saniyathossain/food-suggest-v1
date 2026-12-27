-- The phone app: its own kind of session (a bearer token, never good for /admin), a name and a last day for each session so a person can see
-- where they are signed in, a client's own key on a logged meal so a resent one is not logged twice, settings the app reads at start, and
-- counts of what the app did (per day, never per person or device).

ALTER TABLE sessions
  ADD COLUMN id           bigserial UNIQUE,
  ADD COLUMN kind         text NOT NULL DEFAULT 'web' CHECK (kind IN ('web', 'app')),
  ADD COLUMN device_id    varchar(64),
  ADD COLUMN device_name  varchar(80) NOT NULL DEFAULT '',
  ADD COLUMN last_seen_on varchar(10) NOT NULL DEFAULT '';

ALTER TABLE meal_logs ADD COLUMN client_key varchar(64);
CREATE UNIQUE INDEX meal_logs_client_key_idx ON meal_logs (profile_id, client_key) WHERE client_key IS NOT NULL;

-- An account that is deleted takes everything of the person with it. What was paid stays in the books, without the person.
ALTER TABLE payments
  ALTER COLUMN user_id DROP NOT NULL,
  DROP CONSTRAINT payments_user_id_fkey,
  ADD CONSTRAINT payments_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL;

-- One row: the shape and the limits of `value` are checked by services/app_settings.rs.
CREATE TABLE app_settings (
  id    smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  value jsonb NOT NULL DEFAULT '{}'::jsonb
);
INSERT INTO app_settings (id) VALUES (1);

CREATE TABLE app_events_daily (
  day      varchar(10) NOT NULL,
  name     text NOT NULL CHECK (name IN ('opened', 'screen', 'call_failed', 'crashed', 'update_shown')),
  screen   text NOT NULL DEFAULT '' CHECK (screen IN ('', 'today', 'foods', 'food', 'recipes', 'recipe', 'plan', 'log', 'fasting', 'account', 'more')),
  platform text NOT NULL CHECK (platform IN ('ios', 'android')),
  version  varchar(11) NOT NULL DEFAULT '',
  hits     bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (day, name, screen, platform, version)
);
