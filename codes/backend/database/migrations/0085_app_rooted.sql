-- One more thing the phone app counts: how often it was opened on a phone whose protection was taken off. A number per day, never whose phone.
ALTER TABLE app_events_daily
  DROP CONSTRAINT app_events_daily_name_check,
  ADD CONSTRAINT app_events_daily_name_check CHECK (name IN ('opened', 'screen', 'call_failed', 'crashed', 'update_shown', 'rooted'));
