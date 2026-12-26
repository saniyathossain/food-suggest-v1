-- Suggested meals: chanachur and deep-fried snacks are no longer offered as a meal idea to anybody (the plan's own words advise
-- against salty packets). Both stay in the food list with their verdicts.
UPDATE meal_slots SET items = items - 'chanachur' - 'fried-snacks', updated_at = now() WHERE items ?| ARRAY['chanachur', 'fried-snacks'];
