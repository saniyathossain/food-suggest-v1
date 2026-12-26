-- Photos and transparent pictures for the foods and conditions that still had none, fifth batch. Checked by eye and by each page's own
-- description: the right food, no people or logos, not AI-generated. Licences are the Pixabay Content License, CC0 or public domain; credits
-- are in the CREDITS.md next to the files. Foods without an honest free picture (baby food, borhani, morog polao, brands) stay on the artwork
-- stand-in. Idempotent. Run by migration 0066 and the seeder.
INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/photo-' || pick.name, 'image/webp', 'asset:photos/' || pick.name || '.webp', pick.source, pick.license
FROM (VALUES
  ('food-chicken-feet', 'pixabay', 'Pixabay Content License'),
  ('food-cloves', 'pixabay', 'Pixabay Content License'),
  ('food-cream', 'pixabay', 'Pixabay Content License'),
  ('food-garlic-powder', 'pixabay', 'Pixabay Content License'),
  ('food-ghee', 'pixabay', 'Pixabay Content License'),
  ('food-grape-juice', 'pixabay', 'Pixabay Content License'),
  ('food-pigeon', 'pixabay', 'Pixabay Content License'),
  ('food-ketchup', 'pixabay', 'Pixabay Content License'),
  ('food-french-beans', 'pixabay', 'Pixabay Content License'),
  ('food-cornstarch', 'pixabay', 'Pixabay Content License'),
  ('food-energy-drink', 'pixabay', 'Pixabay Content License'),
  ('condition-pcos', 'pixabay', 'Pixabay Content License'),
  ('condition-anaemia', 'pixabay', 'Pixabay Content License'),
  ('condition-dengue', 'pixabay', 'Pixabay Content License'),
  ('condition-jaundice', 'pixabay', 'Pixabay Content License'),
  ('condition-typhoid', 'pixabay', 'Pixabay Content License'),
  ('condition-viral-fever', 'pixabay', 'Pixabay Content License'),
  ('condition-food-poisoning', 'pixabay', 'Pixabay Content License'),
  ('condition-diarrhoea', 'pixabay', 'Pixabay Content License'),
  ('condition-constipation', 'pixabay', 'Pixabay Content License'),
  ('condition-gastric-ulcer', 'pixabay', 'Pixabay Content License'),
  ('condition-low-blood-pressure', 'pixabay', 'Pixabay Content License'),
  ('food-chomchom', 'wikimedia', 'Public domain'),
  ('food-semai', 'wikimedia', 'CC0 1.0'),
  ('food-chicken-liver', 'wikimedia', 'CC0 1.0'),
  ('food-chicken-gizzard', 'wikimedia', 'CC0 1.0'),
  ('food-peanut-oil', 'wikimedia', 'CC0 1.0'),
  ('food-tehari', 'wordpress', 'CC0 1.0'),
  ('food-falooda', 'wordpress', 'CC0 1.0')
) AS pick(name, source, license)
ON CONFLICT (directory) DO NOTHING;

INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/pixabay-' || pick.name, 'image/webp', 'asset:pixabay/' || pick.name || '.webp', pick.source, pick.license
FROM (VALUES
  ('food-chicken-feet', 'pixabay', 'Pixabay Content License'),
  ('food-cloves', 'pixabay', 'Pixabay Content License'),
  ('food-cream', 'pixabay', 'Pixabay Content License'),
  ('food-garlic-powder', 'pixabay', 'Pixabay Content License'),
  ('food-ghee', 'pixabay', 'Pixabay Content License'),
  ('food-grape-juice', 'pixabay', 'Pixabay Content License'),
  ('food-pigeon', 'pixabay', 'Pixabay Content License'),
  ('food-ketchup', 'pixabay', 'Pixabay Content License'),
  ('food-chomchom', 'wikimedia', 'Public domain'),
  ('food-semai', 'wikimedia', 'CC0 1.0'),
  ('food-chicken-liver', 'wikimedia', 'CC0 1.0'),
  ('food-peanut-oil', 'wikimedia', 'CC0 1.0'),
  ('food-tehari', 'wordpress', 'CC0 1.0'),
  ('food-falooda', 'wordpress', 'CC0 1.0')
) AS pick(name, source, license)
ON CONFLICT (directory) DO NOTHING;

UPDATE foods AS food SET media_id = media.id
FROM media WHERE media.source_url = 'asset:photos/food-' || food.slug || '.webp' AND food.media_id IS NULL;

UPDATE foods AS food SET cutout_media_id = media.id
FROM media WHERE media.source_url = 'asset:pixabay/food-' || food.slug || '.webp' AND food.cutout_media_id IS NULL;

UPDATE conditions AS condition SET media_id = media.id
FROM media WHERE media.source_url = 'asset:photos/condition-' || condition.slug || '.webp' AND condition.media_id IS NULL;
