-- First drafts of what a spoon (level), a cup (240 ml) and a middle-sized piece weigh. Nobody has checked them, so nobody is shown them: a medical reviewer
-- or an admin marks each one in the admin (Recipes, "Spoons, cups and pieces") after weighing it or reading it off a table.
INSERT INTO food_measures (food_id, form, measure, grams)
SELECT foods.id, draft.form, draft.measure, draft.grams FROM (VALUES
  ('white-rice', 'cooked', 'cup', 160), ('white-rice', 'raw-long', 'cup', 185), ('red-rice', 'brown-cooked', 'cup', 195), ('oats', 'cooked', 'cup', 235),
  ('barley', 'cooked', 'cup', 155), ('chira-muri', 'muri', 'cup', 15), ('atta-ruti', 'whole-wheat', 'piece', 40), ('paratha', 'whole-wheat', 'piece', 80),
  ('white-bread', 'white', 'piece', 25), ('brown-bread', 'whole-wheat', 'piece', 30), ('rice-flour', 'flour', 'tea', 3), ('rice-flour', 'flour', 'table', 10),
  ('rice-flour', 'flour', 'cup', 158), ('maida', 'flour', 'tea', 3), ('maida', 'flour', 'table', 8), ('maida', 'flour', 'cup', 125),
  ('suji', 'dry', 'table', 10), ('suji', 'dry', 'cup', 167), ('besan', 'flour', 'tea', 2), ('besan', 'flour', 'table', 6),
  ('besan', 'flour', 'cup', 92), ('masoor-dal', 'boiled', 'table', 12), ('masoor-dal', 'boiled', 'cup', 198), ('moong-dal', 'boiled', 'table', 12),
  ('moong-dal', 'boiled', 'cup', 202), ('motor-dal', 'boiled', 'table', 12), ('motor-dal', 'boiled', 'cup', 196), ('mashkalai', 'boiled', 'table', 12),
  ('mashkalai', 'boiled', 'cup', 180), ('chola', 'boiled', 'table', 10), ('chola', 'boiled', 'cup', 164), ('rajma', 'boiled', 'table', 11),
  ('rajma', 'boiled', 'cup', 177), ('peas', 'boiled', 'table', 10), ('peas', 'boiled', 'cup', 160), ('milk', 'whole', 'tea', 5),
  ('milk', 'whole', 'table', 15), ('milk', 'whole', 'cup', 244), ('doi', 'low-fat', 'tea', 5), ('doi', 'low-fat', 'table', 15),
  ('doi', 'low-fat', 'cup', 245), ('greek-yogurt', 'plain', 'tea', 5), ('greek-yogurt', 'plain', 'table', 15), ('greek-yogurt', 'plain', 'cup', 245),
  ('powdered-milk', 'whole', 'tea', 3), ('powdered-milk', 'whole', 'table', 8), ('powdered-milk', 'whole', 'cup', 128), ('cream', 'heavy', 'tea', 5),
  ('cream', 'heavy', 'table', 15), ('cream', 'heavy', 'cup', 238), ('coconut-milk', 'raw', 'tea', 5), ('coconut-milk', 'raw', 'table', 15),
  ('coconut-milk', 'raw', 'cup', 240), ('egg', 'boiled', 'piece', 50), ('egg', 'raw', 'piece', 50), ('duck-egg', 'raw', 'piece', 70),
  ('quail-egg', 'raw', 'piece', 9), ('apple', 'raw', 'piece', 180), ('banana', 'raw', 'piece', 100), ('guava', 'raw', 'piece', 100),
  ('orange', 'raw', 'piece', 130), ('komola', 'raw', 'piece', 90), ('mosambi', 'raw', 'piece', 130), ('ripe-mango', 'raw', 'cup', 165),
  ('ripe-mango', 'raw', 'piece', 200), ('dates', 'medjool', 'piece', 24), ('amloki', 'raw', 'piece', 20), ('lychee', 'raw', 'piece', 10),
  ('papaya', 'raw', 'cup', 145), ('watermelon', 'raw', 'cup', 152), ('pineapple', 'raw', 'cup', 165), ('grapes', 'raw', 'cup', 151),
  ('grapes', 'raw', 'piece', 5), ('pomegranate', 'raw', 'table', 10), ('pomegranate', 'raw', 'cup', 174), ('lemon', 'raw', 'piece', 58),
  ('kagoji-lebu', 'raw', 'tea', 5), ('kagoji-lebu', 'raw', 'table', 15), ('kagoji-lebu', 'raw', 'piece', 40), ('potato', 'boiled', 'cup', 156),
  ('potato', 'boiled', 'piece', 135), ('sweet-potato', 'boiled', 'cup', 200), ('sweet-potato', 'boiled', 'piece', 130), ('onion', 'raw', 'table', 10),
  ('onion', 'raw', 'cup', 160), ('onion', 'raw', 'piece', 110), ('tomato', 'raw', 'table', 11), ('tomato', 'raw', 'cup', 180),
  ('tomato', 'raw', 'piece', 120), ('carrot', 'raw', 'table', 8), ('carrot', 'raw', 'cup', 128), ('carrot', 'raw', 'piece', 60),
  ('cucumber', 'raw', 'table', 8), ('cucumber', 'raw', 'cup', 104), ('cucumber', 'raw', 'piece', 200), ('green-chili', 'raw', 'piece', 3),
  ('capsicum', 'raw', 'table', 9), ('capsicum', 'raw', 'cup', 149), ('capsicum', 'raw', 'piece', 119), ('cauliflower', 'default', 'cup', 107),
  ('palong-shak', 'boiled', 'cup', 180), ('palong-shak', 'raw', 'cup', 30), ('lal-shak', 'raw', 'cup', 28), ('mishti-kumra', 'boiled', 'cup', 245),
  ('lau', 'boiled', 'cup', 146), ('begun', 'boiled', 'cup', 99), ('dherosh', 'boiled', 'cup', 160), ('dherosh', 'boiled', 'piece', 12),
  ('sugar-gur', 'white', 'tea', 4), ('sugar-gur', 'white', 'table', 13), ('sugar-gur', 'white', 'cup', 200), ('honey', 'raw', 'tea', 7),
  ('honey', 'raw', 'table', 21), ('honey', 'raw', 'cup', 339), ('peanut-butter', 'smooth', 'tea', 5), ('peanut-butter', 'smooth', 'table', 16),
  ('peanut-butter', 'smooth', 'cup', 258), ('peanuts', 'roasted', 'tea', 3), ('peanuts', 'roasted', 'table', 9), ('peanuts', 'roasted', 'cup', 146),
  ('nuts', 'almonds', 'table', 9), ('nuts', 'almonds', 'cup', 143), ('nuts', 'almonds', 'piece', 1), ('cashew', 'raw', 'table', 8),
  ('cashew', 'raw', 'cup', 137), ('chia-seeds', 'default', 'tea', 4), ('chia-seeds', 'default', 'table', 12), ('flaxseed', 'default', 'tea', 3),
  ('flaxseed', 'default', 'table', 10), ('sesame', 'whole', 'tea', 3), ('sesame', 'whole', 'table', 9), ('sesame', 'whole', 'cup', 144),
  ('coconut', 'raw', 'tea', 2), ('coconut', 'raw', 'table', 5), ('coconut', 'raw', 'cup', 80), ('raisins', 'dark', 'tea', 3),
  ('raisins', 'dark', 'table', 9), ('raisins', 'dark', 'cup', 145), ('turmeric', 'ground', 'tea', 3), ('turmeric', 'ground', 'table', 9),
  ('cumin', 'seed', 'tea', 2), ('cumin', 'seed', 'table', 6), ('black-pepper', 'ground', 'tea', 2), ('black-pepper', 'ground', 'table', 7),
  ('ginger-garlic', 'garlic', 'tea', 5), ('ginger-garlic', 'garlic', 'table', 15), ('ginger-garlic', 'garlic', 'piece', 3), ('ginger-garlic', 'ginger', 'tea', 5),
  ('ginger-garlic', 'ginger', 'table', 15), ('ketchup', 'catsup', 'tea', 6), ('ketchup', 'catsup', 'table', 17), ('ketchup', 'catsup', 'cup', 240),
  ('soy-sauce', 'shoyu', 'tea', 5), ('soy-sauce', 'shoyu', 'table', 16), ('soy-sauce', 'shoyu', 'cup', 255), ('biscuits', 'marie', 'piece', 6)
) AS draft (food, form, measure, grams)
JOIN foods ON foods.slug = draft.food
JOIN food_variants ON food_variants.food_id = foods.id AND food_variants.slug = draft.form
ON CONFLICT (food_id, form, measure) DO NOTHING;
