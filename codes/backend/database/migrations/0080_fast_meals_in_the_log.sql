-- Ramadan pack, step 4: the two meals of a fasting day can be logged too. `sehri` and `iftar` are the names the times and the menus use.
ALTER TABLE meal_logs DROP CONSTRAINT meal_logs_meal_check;
ALTER TABLE meal_logs ADD CONSTRAINT meal_logs_meal_check CHECK (meal IN ('sehri', 'breakfast', 'lunch', 'snack', 'iftar', 'dinner'));
