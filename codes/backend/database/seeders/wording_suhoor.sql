-- The meal before dawn is called suhoor (সুহুর) wherever people read it. The code name of the meal (diet_mode_slots.slug = 'sehri') stays, and so
-- does the published title of the Islamic Foundation's table. Idempotent. Run by migration 0076 and, last, by the seeder.
CREATE FUNCTION pg_temp.suhoor(words text) RETURNS text LANGUAGE sql IMMUTABLE AS $$
  SELECT replace(replace(replace(replace(replace(words, 'সেহরিতে', 'সুহুরে'), 'সেহরির', 'সুহুরের'), 'সেহরি', 'সুহুর'), 'Sehri', 'Suhoor'), 'sehri', 'suhoor')
$$;

UPDATE diet_modes SET summary = pg_temp.suhoor(summary::text)::jsonb WHERE summary::text ~ '[Ss]ehri|সেহরি';
UPDATE diet_mode_slots SET name = pg_temp.suhoor(name::text)::jsonb WHERE name::text ~ '[Ss]ehri|সেহরি';
UPDATE diet_mode_tips SET text = pg_temp.suhoor(text::text)::jsonb WHERE text::text ~ '[Ss]ehri|সেহরি';
UPDATE diet_mode_conditions SET reason = pg_temp.suhoor(reason::text)::jsonb WHERE reason::text ~ '[Ss]ehri|সেহরি';
UPDATE diet_mode_cautions SET reason = pg_temp.suhoor(reason::text)::jsonb WHERE reason::text ~ '[Ss]ehri|সেহরি';
UPDATE sources SET title = pg_temp.suhoor(title::text)::jsonb WHERE title::text ~ '[Ss]ehri|সেহরি';
UPDATE posts SET body = pg_temp.suhoor(body::text)::jsonb WHERE body::text ~ '[Ss]ehri|সেহরি';
UPDATE recipes SET slug = pg_temp.suhoor(slug), summary = pg_temp.suhoor(summary::text)::jsonb, steps = pg_temp.suhoor(steps::text)::jsonb, tips = pg_temp.suhoor(tips::text)::jsonb
WHERE (slug || summary::text || steps::text || tips::text) ~ '[Ss]ehri|সেহরি';

DROP FUNCTION pg_temp.suhoor(text);
