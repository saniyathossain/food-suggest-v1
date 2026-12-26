-- Addresses that a page turns into a link are web addresses only: never javascript:, data: or another scheme, whichever way the row is
-- written (admin, import, sync, seeder or by hand).
ALTER TABLE sources ADD CONSTRAINT sources_url_is_web CHECK (url ~* '^https?://[^[:space:]]+$');
ALTER TABLE recipes ADD CONSTRAINT recipes_video_url_is_web CHECK (video_url ~* '^https?://[^[:space:]]+$');
ALTER TABLE sync_platforms ADD CONSTRAINT sync_platforms_docs_url_is_web CHECK (docs_url ~* '^https?://[^[:space:]]+$');
