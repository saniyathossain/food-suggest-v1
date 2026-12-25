-- Photos for the foods and conditions that had none, fourth batch (Pixabay Content License, checked by eye: the right food or dish, no people or
-- logos, not AI-generated; credits in database/assets/photos/CREDITS.md). Foods without a fitting picture (brands, babies, live birds) stay
-- on the artwork stand-in. Idempotent. Run by migration 0058 and the seeder.
INSERT INTO media (directory, mime, source_url, source, license)
SELECT 'media/photo-' || pick.name, 'image/webp', 'asset:photos/' || pick.name || '.webp', 'pixabay', 'Pixabay Content License'
FROM (VALUES
  ('food-pangas'),
  ('food-lettuce'),
  ('food-soybean-oil'),
  ('food-cauliflower'),
  ('food-kohlrabi'),
  ('food-spring-onion'),
  ('food-pear'),
  ('food-katla'),
  ('food-mrigel'),
  ('food-koral'),
  ('food-salmon'),
  ('food-pistachio'),
  ('food-rice-flour'),
  ('food-dhundul'),
  ('food-komola'),
  ('food-kagoji-lebu'),
  ('food-plum'),
  ('food-peach'),
  ('food-blueberry'),
  ('food-cardamom'),
  ('food-fennel-seed'),
  ('food-mustard-seed'),
  ('food-tomato-paste'),
  ('food-banana-puree'),
  ('food-pizza'),
  ('food-burger'),
  ('food-french-toast'),
  ('food-pastry'),
  ('food-croissant'),
  ('food-chocolate-cake'),
  ('food-vanilla-cake'),
  ('food-cheesecake'),
  ('food-brownie'),
  ('food-doughnut'),
  ('food-cookie'),
  ('food-muffin'),
  ('food-orange-juice'),
  ('food-apple-juice'),
  ('food-pineapple-juice'),
  ('food-pomegranate-juice'),
  ('food-mango-juice'),
  ('food-carrot-juice'),
  ('food-tomato-juice'),
  ('food-milkshake'),
  ('food-hot-chocolate'),
  ('food-chocolate-milk'),
  ('food-espresso'),
  ('food-lemon-tea'),
  ('food-almond-milk'),
  ('food-kacchi-biryani'),
  ('food-badam-sharbat'),
  ('food-rooh-afza'),
  ('food-rasgulla'),
  ('food-rasmalai'),
  ('food-firni'),
  ('food-broiler-chicken'),
  ('food-layer-chicken'),
  ('food-sonali-chicken'),
  ('food-deshi-chicken'),
  ('food-roasting-chicken'),
  ('food-chicken-wing'),
  ('condition-hypertension'),
  ('condition-high-cholesterol'),
  ('condition-gout'),
  ('condition-acid-reflux')
) AS pick(name)
ON CONFLICT (directory) DO NOTHING;

UPDATE foods AS food SET media_id = media.id
FROM media WHERE media.source_url = 'asset:photos/food-' || food.slug || '.webp' AND food.media_id IS NULL;

UPDATE conditions AS condition SET media_id = media.id
FROM media WHERE media.source_url = 'asset:photos/condition-' || condition.slug || '.webp' AND condition.media_id IS NULL;
