-- The website counts what the app counts: pages by kind, a few things done, and how fast a page was (good, fair or poor). Still a number per
-- day, never whose.
ALTER TABLE app_events_daily
  ADD COLUMN grade text NOT NULL DEFAULT '' CHECK (grade IN ('', 'good', 'fair', 'poor')),
  DROP CONSTRAINT app_events_daily_name_check,
  DROP CONSTRAINT app_events_daily_platform_check,
  DROP CONSTRAINT app_events_daily_screen_check,
  DROP CONSTRAINT app_events_daily_pkey,
  ADD CONSTRAINT app_events_daily_name_check CHECK (name IN ('opened', 'screen', 'call_failed', 'crashed', 'update_shown', 'rooted', 'signed_up',
    'plan_made', 'dish_counted', 'idea_made', 'installed', 'speed_paint', 'speed_reply', 'speed_shift')),
  ADD CONSTRAINT app_events_daily_platform_check CHECK (platform IN ('ios', 'android', 'web')),
  ADD CONSTRAINT app_events_daily_screen_check CHECK (screen IN ('', 'today', 'foods', 'food', 'recipes', 'recipe', 'cook', 'maker', 'idea', 'plan',
    'log', 'fasting', 'medicines', 'medicine', 'condition', 'read', 'article', 'bmi', 'pricing', 'sign_in', 'account', 'more')),
  ADD CONSTRAINT app_events_daily_graded_check CHECK ((grade <> '') = (name IN ('speed_paint', 'speed_reply', 'speed_shift'))),
  ADD PRIMARY KEY (day, name, screen, platform, version, grade);
