-- Photos for the 36 recipes added in recipes_more.sql (Pixabay Content License, checked by eye: the right dish or its main food, no faces or
-- logos, not AI-generated; credits in database/assets/photos/CREDITS.md). A few are the main ingredient rather than the finished dish.
-- Idempotent. Run by migration 0062 and by the seeder, after recipes_more.sql.
INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/photo-' || pick.name, 'image/webp', 'asset:photos/' || pick.name || '.webp', 'pixabay', 'Pixabay Content License'
FROM (VALUES
  ('recipe-palong-shak-moong-dal'),
  ('recipe-pabda-jhol'),
  ('recipe-koi-tomato-jhol'),
  ('recipe-shorshe-ilish-bhapa'),
  ('recipe-chingri-lau'),
  ('recipe-lemon-grilled-tilapia'),
  ('recipe-deshi-chicken-soup'),
  ('recipe-egg-palong-scramble'),
  ('recipe-chola-dal-curry'),
  ('recipe-rajma-curry'),
  ('recipe-red-rice-vegetable-polao'),
  ('recipe-baby-rice-moong-puree'),
  ('recipe-lau-shorba'),
  ('recipe-potol-bhaji'),
  ('recipe-korola-bhaji'),
  ('recipe-kochu-shak-bhaji'),
  ('recipe-mishti-kumra-bhaji'),
  ('recipe-cabbage-peas-torkari'),
  ('recipe-phulkopi-bhaji'),
  ('recipe-carrot-beetroot-salad'),
  ('recipe-tomato-bhorta'),
  ('recipe-cucumber-doi-raita'),
  ('recipe-moringa-leaves-bhaji'),
  ('recipe-dherosh-bhaji'),
  ('recipe-ruti-mixed-sabzi'),
  ('recipe-oats-banana-porridge'),
  ('recipe-low-oil-jhalmuri'),
  ('recipe-vegetable-omelette'),
  ('recipe-mung-sprouts-chaat'),
  ('recipe-roasted-chola-chaat'),
  ('recipe-lemon-ginger-warm-water'),
  ('recipe-salted-lassi'),
  ('recipe-haldi-doodh'),
  ('recipe-rice-kanji'),
  ('recipe-bel-sharbat'),
  ('recipe-barley-vegetable-soup')
) AS pick(name)
WHERE NOT EXISTS (SELECT 1 FROM media m WHERE m.source_url = 'asset:photos/' || pick.name || '.webp');

UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-palong-shak-moong-dal.webp') WHERE slug = 'palong-shak-moong-dal' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-pabda-jhol.webp') WHERE slug = 'pabda-jhol' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-koi-tomato-jhol.webp') WHERE slug = 'koi-tomato-jhol' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-shorshe-ilish-bhapa.webp') WHERE slug = 'shorshe-ilish-bhapa' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-chingri-lau.webp') WHERE slug = 'chingri-lau' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-lemon-grilled-tilapia.webp') WHERE slug = 'lemon-grilled-tilapia' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-deshi-chicken-soup.webp') WHERE slug = 'deshi-chicken-soup' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-egg-palong-scramble.webp') WHERE slug = 'egg-palong-scramble' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-chola-dal-curry.webp') WHERE slug = 'chola-dal-curry' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-rajma-curry.webp') WHERE slug = 'rajma-curry' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-red-rice-vegetable-polao.webp') WHERE slug = 'red-rice-vegetable-polao' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-baby-rice-moong-puree.webp') WHERE slug = 'baby-rice-moong-puree' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-lau-shorba.webp') WHERE slug = 'lau-shorba' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-potol-bhaji.webp') WHERE slug = 'potol-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-korola-bhaji.webp') WHERE slug = 'korola-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-kochu-shak-bhaji.webp') WHERE slug = 'kochu-shak-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-mishti-kumra-bhaji.webp') WHERE slug = 'mishti-kumra-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-cabbage-peas-torkari.webp') WHERE slug = 'cabbage-peas-torkari' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-phulkopi-bhaji.webp') WHERE slug = 'phulkopi-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-carrot-beetroot-salad.webp') WHERE slug = 'carrot-beetroot-salad' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-tomato-bhorta.webp') WHERE slug = 'tomato-bhorta' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-cucumber-doi-raita.webp') WHERE slug = 'cucumber-doi-raita' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-moringa-leaves-bhaji.webp') WHERE slug = 'moringa-leaves-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-dherosh-bhaji.webp') WHERE slug = 'dherosh-bhaji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-ruti-mixed-sabzi.webp') WHERE slug = 'ruti-mixed-sabzi' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-oats-banana-porridge.webp') WHERE slug = 'oats-banana-porridge' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-low-oil-jhalmuri.webp') WHERE slug = 'low-oil-jhalmuri' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-vegetable-omelette.webp') WHERE slug = 'vegetable-omelette' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-mung-sprouts-chaat.webp') WHERE slug = 'mung-sprouts-chaat' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-roasted-chola-chaat.webp') WHERE slug = 'roasted-chola-chaat' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-lemon-ginger-warm-water.webp') WHERE slug = 'lemon-ginger-warm-water' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-salted-lassi.webp') WHERE slug = 'salted-lassi' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-haldi-doodh.webp') WHERE slug = 'haldi-doodh' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-rice-kanji.webp') WHERE slug = 'rice-kanji' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-bel-sharbat.webp') WHERE slug = 'bel-sharbat' AND media_id IS NULL;
UPDATE recipes SET media_id = (SELECT id FROM media WHERE source_url = 'asset:photos/recipe-barley-vegetable-soup.webp') WHERE slug = 'barley-vegetable-soup' AND media_id IS NULL;
