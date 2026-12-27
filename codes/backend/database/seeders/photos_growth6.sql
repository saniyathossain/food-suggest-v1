-- Photos (44) and transparent pictures (20) for the foods of catalog_growth4.sql, sixth batch. Checked by eye and by each page's own
-- tags: the right food, no people or logos, not AI-generated. Credits are in the CREDITS.md next to the files. Foods without an honest free
-- picture (most small river fish, several shak) stay on the artwork stand-in. Idempotent. Run by migration 0087 and the seeder.
INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/photo-' || pick.name, 'image/webp', 'asset:photos/' || pick.name || '.webp', 'pixabay', 'Pixabay Content License'
FROM (VALUES
  ('food-amra'),
  ('food-arboroi'),
  ('food-asparagus'),
  ('food-bathua-shak'),
  ('food-bilati-dhonepata'),
  ('food-bombay-morich'),
  ('food-brussels-sprouts'),
  ('food-celery'),
  ('food-chalkumra'),
  ('food-china-cabbage'),
  ('food-china-shak'),
  ('food-chukur'),
  ('food-dried-apricot'),
  ('food-durian'),
  ('food-grapefruit'),
  ('food-jamrul'),
  ('food-kacha-am'),
  ('food-kacha-kathal'),
  ('food-kakrol'),
  ('food-karamcha'),
  ('food-kathal-bichi'),
  ('food-kochur-mukhi'),
  ('food-kolar-mocha'),
  ('food-leek'),
  ('food-lobster'),
  ('food-lotkon'),
  ('food-mangosteen'),
  ('food-methi-shak'),
  ('food-motor-shak'),
  ('food-nectarine'),
  ('food-nunia-shak'),
  ('food-prunes'),
  ('food-pudina'),
  ('food-rambutan'),
  ('food-red-cabbage'),
  ('food-shakalu'),
  ('food-shalgom'),
  ('food-shimul-alu'),
  ('food-shol'),
  ('food-snow-peas'),
  ('food-soursop'),
  ('food-squid'),
  ('food-tal'),
  ('food-thankuni')
) AS pick(name)
ON CONFLICT (directory) DO NOTHING;

INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/pixabay-' || pick.name, 'image/webp', 'asset:pixabay/' || pick.name || '.webp', 'pixabay', 'Pixabay Content License'
FROM (VALUES
  ('food-amra'),
  ('food-arboroi'),
  ('food-bombay-morich'),
  ('food-brussels-sprouts'),
  ('food-celery'),
  ('food-chalkumra'),
  ('food-china-shak'),
  ('food-chukur'),
  ('food-durian'),
  ('food-grapefruit'),
  ('food-kacha-am'),
  ('food-kakrol'),
  ('food-kochur-mukhi'),
  ('food-nectarine'),
  ('food-prunes'),
  ('food-pudina'),
  ('food-snow-peas'),
  ('food-soursop'),
  ('food-squid'),
  ('food-tal')
) AS pick(name)
ON CONFLICT (directory) DO NOTHING;

UPDATE foods AS food SET media_id = media.id
FROM media WHERE media.source_url = 'asset:photos/food-' || food.slug || '.webp' AND food.media_id IS NULL;

UPDATE foods AS food SET cutout_media_id = media.id
FROM media WHERE media.source_url = 'asset:pixabay/food-' || food.slug || '.webp' AND food.cutout_media_id IS NULL;
