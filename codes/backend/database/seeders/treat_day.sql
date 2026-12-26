-- The favourites of the treat day, with a lighter dish from the home kitchen for each, who is asked to see a doctor first, and the feature
-- in every tier. Whether a favourite is served is up to the food rules, never to this list. Idempotent. Run by migration 0082 and by the seeder.
INSERT INTO treat_dishes (food_id, judged_as, is_main, allergens, beside_recipe_id, swap_recipe_id, sort)
SELECT food.id, judge.id, pick.is_main, pick.allergens::jsonb, beside.id, swap.id, pick.sort
FROM (VALUES
  ('kacchi-biryani', 'biryani', true, '["milk", "tree_nut"]', 'shosha-tomato-salad', 'red-rice-vegetable-polao', 0),
  ('tehari', 'biryani', true, '["milk"]', 'shosha-tomato-salad', 'chicken-jhol-skinless', 1),
  ('morog-polao', 'biryani', true, '["milk", "tree_nut"]', 'shosha-tomato-salad', 'lemon-grilled-tilapia', 2),
  ('beef', NULL, true, '[]', 'cucumber-doi-raita', 'shorshe-ilish-bhapa', 3),
  ('paratha', NULL, true, '["gluten"]', 'shosha-tomato-salad', 'egg-bhuna-tomato', 4),
  ('fuchka', NULL, false, '["gluten"]', 'lebu-pani-no-sugar', 'mung-sprouts-chaat', 5),
  ('chotpoti', NULL, false, '["egg", "gluten"]', 'lebu-pani-no-sugar', 'roasted-chola-chaat', 6),
  ('fried-snacks', NULL, false, '["gluten"]', 'shosha-tomato-salad', 'low-oil-jhalmuri', 7),
  ('jilapi', 'mishti', false, '["gluten", "milk"]', NULL, 'fruit-chaat', 8),
  ('mishti', NULL, false, '["milk", "gluten"]', NULL, 'fruit-chaat', 9),
  ('mishti-doi', 'mishti', false, '["milk"]', NULL, 'doi-with-fruit', 10),
  ('payesh', 'mishti', false, '["milk", "tree_nut"]', NULL, 'doi-with-fruit', 11),
  ('sandesh', 'mishti', false, '["milk", "tree_nut"]', NULL, 'fruit-chaat', 12),
  ('ice-cream', NULL, false, '["milk", "egg", "tree_nut"]', NULL, 'doi-with-fruit', 13),
  ('chocolate', NULL, false, '["milk", "soy", "tree_nut", "peanut"]', NULL, 'fruit-chaat', 14),
  ('cake', NULL, false, '["gluten", "egg", "milk"]', NULL, 'doi-with-fruit', 15)
) AS pick (food, judged, is_main, allergens, beside, swap, sort)
JOIN foods food ON food.slug = pick.food
JOIN recipes swap ON swap.slug = pick.swap
LEFT JOIN foods judge ON judge.slug = pick.judged
LEFT JOIN recipes beside ON beside.slug = pick.beside
WHERE pick.judged IS NULL OR judge.id IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO treat_ask_first (basis, key) VALUES ('pregnancy', 'pregnant'), ('generic', 'insulin'), ('generic', 'gliclazide')
ON CONFLICT DO NOTHING;

-- free for everybody; the tier editor can change it
INSERT INTO tier_features (tier_id, feature, value) SELECT id, 'treat_day', 1 FROM tiers
ON CONFLICT (tier_id, feature) DO NOTHING;
