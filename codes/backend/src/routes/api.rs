use crate::app::http::controllers::{sync, admin, auth, billing, catalog, devices, dishes, family, fast_menu, fasting, fasting_admin, fasting_year, health, insights, details, kitchen, library, links, me, meals, modes, ops, options, pairs, phone_app, places, plan, staff, time_methods, trap, treat_day};
use crate::app::exceptions::AppError;
use crate::app::http::middleware::{require_admin, sanitize_file, shut_out, unchanged};
use crate::bootstrap::AppState;
use crate::app::services::media::MAX_UPLOAD_BYTES;
use axum::extract::DefaultBodyLimit;
use axum::middleware::{from_fn, from_fn_with_state};
use axum::routing::{any, delete, get, patch, post, put};
use axum::Router;

/// An address the API does not have: JSON like every other answer, never the app's page.
async fn unknown() -> AppError {
    AppError::NotFound("address")
}

/// `/api/v1/...` — public reads are cacheable; `/admin` needs the bearer token.
pub fn router(state: &AppState) -> Router<AppState> {
    let admin = Router::new()
        .route("/catalog", get(admin::catalog))
        .route("/options/{kind}", get(options::list))
        .route("/links", get(links::admin_list).post(links::create))
        .route("/links/{id}", patch(links::update).delete(links::delete))
        .route("/food-rules", put(admin::upsert_rule))
        .route("/food-rules/bulk", post(ops::bulk_rules))
        .route("/food-rules/export", get(ops::export_rules))
        .route("/food-rules/import", post(ops::import_rules).layer(DefaultBodyLimit::max(2 * 1024 * 1024 + 64 * 1024)).layer(from_fn(sanitize_file)))
        .route("/coverage", get(ops::coverage))
        .route("/audit", get(ops::audit))
        .route("/app", get(phone_app::admin_show).put(phone_app::admin_save))
        .route("/app/passing-on/test", post(phone_app::admin_try_passing_on))
        .route("/calendar", get(ops::calendar))
        .route("/tiers/{slug}/preview", post(ops::preview_tier))
        .route("/media/usage", get(ops::media_usage))
        .route("/traffic", get(ops::traffic))
        .route("/counts", get(ops::section_counts))
        .route("/plan-mix", get(ops::plan_mix))
        .route("/food-rules/{id}", delete(admin::delete_rule))
        .route("/food-rules/{id}/review", post(admin::review_rule))
        .route("/conditions/{slug}/review", post(admin::review_condition))
        .route("/foods", post(admin::create_food))
        .route("/foods/{slug}", patch(admin::update_food).delete(admin::delete_food))
        .route("/conditions/{slug}", patch(admin::update_condition))
        .route("/conditions/{slug}/details", put(details::put))
        .route("/modes", get(admin::modes))
        .route("/modes/{slug}", patch(admin::update_mode))
        .route("/modes/{slug}/menu", get(fast_menu::show).post(fast_menu::add))
        .route("/kitchen", get(kitchen::admin_list))
        .route("/kitchen/moods/{id}", patch(kitchen::switch_mood))
        .route("/kitchen/patterns/{id}", patch(kitchen::switch_pattern))
        .route("/kitchen/measures", get(kitchen::measures))
        .route("/kitchen/measures/{id}", patch(kitchen::save_measure))
        .route("/treats", get(treat_day::list).post(treat_day::add))
        .route("/treats/{id}", patch(treat_day::update).delete(treat_day::remove))
        .route("/menu-dishes/{id}", patch(fast_menu::reorder).delete(fast_menu::remove))
        .route("/mode-notes", get(modes::notes))
        .route("/mode-notes/{kind}/{id}/review", post(modes::review_note))
        .route("/fasting", get(fasting::seasons))
        .route("/fasting/seasons/{id}", patch(fasting::update_season))
        .route("/fasting/months", get(fasting_admin::months))
        .route("/fasting/months/{id}", patch(fasting_admin::update_month))
        .route("/fasting/methods", get(time_methods::methods))
        .route("/fasting/methods/{slug}", put(time_methods::save_method))
        .route("/fasting/countries", get(time_methods::countries))
        .route("/fasting/countries/{code}", put(time_methods::save_country))
        .route("/fast-days", get(fasting_admin::fast_days))
        .route("/fast-days/{slug}", put(fasting_admin::save_fast_day))
        .route("/fast-days/{slug}/notes/{madhab}", put(fasting_admin::save_note))
        .route("/fasting/times/import", post(fasting::import_times).layer(DefaultBodyLimit::max(1024 * 1024)).layer(from_fn(sanitize_file)))
        .route("/users", get(staff::users))
        .route("/users/{id}", patch(staff::update_user))
        .route("/tiers", get(staff::tiers))
        .route("/tiers/{slug}", patch(staff::update_tier))
        .route("/generics", get(staff::generics))
        .route("/generics/{slug}/sync", post(staff::sync_label))
        .route("/generics/{slug}/media", patch(staff::set_generic_media))
        .route("/medicines", get(staff::medicines))
        .route("/medicines/import", post(staff::import_medicines).layer(DefaultBodyLimit::max(6 * 1024 * 1024)).layer(from_fn(sanitize_file)))
        .route("/gateways", get(billing::admin_gateways).post(billing::create_gateway))
        .route("/gateways/{slug}", patch(billing::update_gateway))
        .route("/gateways/{slug}/check", post(billing::check_gateway))
        .route("/sync-sources", get(sync::list).post(sync::create))
        .route("/sync-sources/test", post(sync::test))
        .route("/sync-sources/{slug}", patch(sync::update).delete(sync::destroy))
        .route("/sync-sources/{slug}/run", post(sync::run))
        .route("/sync-runs", get(sync::runs))
        .route("/payments", get(billing::admin_payments))
        .route("/payments/{id}", patch(billing::decide_payment))
        .route("/recipes", get(admin::recipes))
        .route("/recipes/{slug}", patch(admin::publish_recipe).delete(admin::delete_recipe))
        .route("/posts", get(admin::posts))
        .route("/posts/{slug}", patch(admin::publish_post).delete(admin::delete_post))
        .route("/cache", delete(admin::flush_cache))
        .route("/media", get(admin::media_index).post(admin::media_store))
        .route("/media/{id}", delete(admin::media_destroy))
        .route(
            "/media/upload",
            post(admin::media_upload).layer(DefaultBodyLimit::max(MAX_UPLOAD_BYTES + 64 * 1024)),
        )
        .route_layer(from_fn_with_state(state.clone(), require_admin));

    Router::new()
        .route("/health", get(health::show))
        .route("/bootstrap", get(catalog::bootstrap))
        .route("/search-index", get(catalog::search_index))
        .route("/conditions/{slug}", get(catalog::condition))
        .route("/foods", get(catalog::foods))
        .route("/links", get(links::list))
        .route("/pairs", get(pairs::list))
        .route("/library/medicines", get(library::list))
        .route("/library/medicines/check", get(library::check))
        .route("/library/medicines/{slug}", get(library::detail))
        .route("/foods/{slug}", get(catalog::food))
        .route("/modes/{slug}", get(catalog::mode))
        .route("/places", get(places::list))
        .route("/places/dots", get(places::dots))
        .route("/fasting", get(fasting::show))
        .route("/fasting/calendar", get(fasting_year::calendar))
        .route("/recipes", get(catalog::recipes))
        .route("/recipes/figures", post(kitchen::figures))
        .route("/kitchen/moods", get(kitchen::moods))
        .route("/kitchen/idea", post(kitchen::idea))
        .route("/recipes/{slug}", get(catalog::recipe))
        .route("/posts", get(catalog::posts))
        .route("/posts/{slug}", get(catalog::post))
        .route("/plan", post(plan::build))
        .route("/tiers", get(me::tiers))
        .route("/auth/register", post(auth::register))
        .route("/auth/login", post(auth::login))
        .route("/auth/token", post(phone_app::sign_in))
        .route("/auth/token/register", post(phone_app::register))
        .route("/auth/logout", post(auth::logout))
        .route("/auth/me", get(auth::me))
        .route("/auth/forgot", post(auth::forgot))
        .route("/auth/reset", post(auth::reset))
        .route("/app/config", get(phone_app::config))
        .route("/app/events", post(phone_app::events))
        .route("/me", delete(devices::delete_account))
        .route("/me/devices", get(devices::list).delete(devices::end_others))
        .route("/me/devices/{id}", delete(devices::end_one))
        .route("/me/profiles", get(me::profiles).post(me::create_profile))
        .route("/me/profiles/{id}", put(me::update_profile).delete(me::delete_profile))
        .route("/me/profiles/{id}/treat-day", put(treat_day::choose))
        .route("/me/profiles/{id}/treat-day/move", post(treat_day::shift))
        .route("/me/profiles/{id}/fasting", get(fasting_year::choice).put(fasting_year::choose))
        .route("/me/profiles/{id}/labs", post(me::add_lab))
        .route("/me/profiles/{id}/labs/{lab}", delete(me::delete_lab))
        .route("/me/profiles/{id}/medicines", get(me::medicines).post(me::add_medicine))
        .route("/me/profiles/{id}/medicines/{row}", patch(me::stop_medicine))
        .route("/me/profiles/{id}/meals", get(meals::day).post(meals::add))
        .route("/me/profiles/{id}/meals/range", get(meals::range))
        .route("/me/profiles/{id}/meals/dishes", post(dishes::eat))
        .route("/me/profiles/{id}/meals/dishes/{entry}", delete(dishes::forget))
        .route("/me/profiles/{id}/meals/{entry}", delete(meals::remove))
        .route("/me/dishes", get(dishes::list))
        .route("/me/dishes/{key}", put(dishes::keep).delete(dishes::remove))
        .route("/me/profiles/{id}/report/weekly", get(insights::weekly))
        .route("/me/profiles/{id}/shares", get(family::recipients).post(family::share))
        .route("/me/profiles/{id}/shares/{user}", delete(family::unshare))
        .route("/me/shared", get(family::shared))
        .route("/me/shared/{id}/plan", get(family::shared_plan))
        .route("/me/export", get(insights::export))
        .route("/me/plan", get(me::plan))
        .route("/medicines/search", get(me::search_medicines))
        .route("/billing/gateways", get(billing::gateways))
        .route("/billing/return/{id}", get(billing::gateway_return).post(billing::gateway_return))
        .route("/me/checkout", post(billing::checkout))
        .route("/me/payments", get(billing::my_payments))
        .route("/me/payments/{id}/reference", post(billing::submit_reference))
        .route("/internal/licence/keys", any(trap::show))
        .route("/internal/content/unlock", any(trap::show))
        .route("/internal/accounts/export", any(trap::show))
        .nest("/admin", admin)
        .fallback(unknown)
        .layer(from_fn(unchanged))
        .layer(from_fn_with_state(state.clone(), shut_out))
}

/// Every route, for `food route:list` (method, path, guard, description). Keep in step with `router` above.
pub const ROUTES: &[(&str, &str, &str, &str)] = &[
    ("GET", "/api/v1/health", "public", "liveness + active drivers"),
    ("GET", "/api/v1/bootstrap", "public", "home screen data"),
    ("GET", "/api/v1/search-index", "public", "habits and medicine generics for the in-app search (one language)"),
    ("GET", "/api/v1/conditions/{slug}", "public", "condition: foods, timing, habits, sources"),
    ("GET", "/api/v1/foods", "public", "food search"),
    ("GET", "/api/v1/links", "public", "what is linked to X: ?from=food:rice (kind:key, required) &to=condition|medicine|allergen|criterion|food &verdict= &q= &cursor= &limit= (cursor-paged, stricter verdict wins per pair, counts per kind)"),
    ("GET", "/api/v1/pairs", "public", "food combinations: ?food=slug &kind=pairs_well|boosts_absorption|avoid_together|keep_apart &q= &sort=kind|az &cursor= &limit= (cursor-paged, counts per kind); a food's own pairs also ride on GET /foods/{slug}"),
    ("GET", "/api/v1/admin/links", "admin", "every link, both ends and both languages: ?from= &to= &verdict= &q= &page= &per_page="),
    ("POST", "/api/v1/admin/links", "editor", "add a link; written to the table that holds that kind of pair (rules, medicine notes, allergens, else links)"),
    ("PATCH", "/api/v1/admin/links/{id}", "editor", "change a link's verdict, reason, source or on/off (id from the list: link:12, rule:55 …)"),
    ("DELETE", "/api/v1/admin/links/{id}", "editor", "delete a link"),
    ("GET", "/api/v1/library/medicines", "public", "medicine library: ?q= &group= &timing= &sort=az|conflicts &cursor= &limit= (cursor-paged, groups with live counts)"),
    ("GET", "/api/v1/library/medicines/check", "public", "what is recorded among up to 10 medicines and with food: ?with=slug,slug"),
    ("GET", "/api/v1/library/medicines/{slug}", "public", "one medicine: how it is taken, food notes, medicine conflicts, brands, same-group medicines"),
    ("POST", "/api/v1/plan", "public", "merged day plan"),
    ("GET", "/", "public", "home page shell, next meal image preloaded"),
    ("GET", "/media/{id}", "public", "media variant from storage"),
    ("GET", "/api/v1/modes/{slug}", "public", "diet mode: meals, tips, condition fit"),
    ("GET", "/api/v1/places", "public", "places to fast in, districts of Bangladesh first; ?q= &cursor= &limit= &value="),
    ("GET", "/api/v1/places/dots", "public", "code, latitude and longitude of places, for the browser to find the nearest; ?zone="),
    ("GET", "/api/v1/fasting", "public", "the fast that is on or comes next: ?place= (&method= &night=) gives its days, suhoor and iftar times and what comes next (null when none is known)"),
    ("GET", "/api/v1/tiers", "public", "tiers and what each includes"),
    ("POST", "/api/v1/auth/register", "public", "create an account (signs in)"),
    ("POST", "/api/v1/auth/login", "public", "sign in (session cookie); 5 tries per 15 min for one device or address"),
    ("POST", "/api/v1/auth/token", "public", "sign in of the phone app: a bearer token in the answer instead of a cookie; same limits; never opens /admin"),
    ("POST", "/api/v1/auth/token/register", "public", "create an account from the phone app, with its token"),
    ("GET", "/api/v1/app/config", "public", "settings the phone app reads at start, in one language"),
    ("POST", "/api/v1/app/events", "public", "counts of the phone app per day: no account, device or address kept"),
    ("ANY", "/api/v1/internal/{licence/keys|content/unlock|accounts/export}", "trap", "nothing of ours calls these: made-up records, and the third call shuts the caller out for 15 minutes"),
    ("DELETE", "/api/v1/me", "session", "delete my account and all of my data for good (password again)"),
    ("GET", "/api/v1/me/devices", "session", "where I am signed in"),
    ("DELETE", "/api/v1/me/devices", "session", "sign out of my other devices"),
    ("DELETE", "/api/v1/me/devices/{id}", "session", "sign one device out"),
    ("GET", "/api/v1/admin/app", "admin", "settings of the phone app and its counts of 30 days"),
    ("PUT", "/api/v1/admin/app", "admin", "save the settings of the phone app (audited)"),
    ("POST", "/api/v1/auth/logout", "session", "sign out"),
    ("GET", "/api/v1/auth/me", "session", "who is signed in, tier and features"),
    ("POST", "/api/v1/auth/forgot", "public", "mail a one-hour reset link (204; 503 no_mail while no mail account is set up)"),
    ("POST", "/api/v1/auth/reset", "public", "set a new password with the link"),
    ("GET", "/api/v1/fasting/calendar", "public", "any 62 days: lunar date, fasts and times (official or calculated) by day; ?place= &method= &night= &from= &days= &keep= &madhab="),
    ("GET", "/api/v1/me/profiles", "session", "profiles with conditions, medicines, history"),
    ("POST", "/api/v1/me/profiles", "session", "add a profile (tier: profiles)"),
    ("PUT", "/api/v1/me/profiles/{id}", "session", "save a profile"),
    ("DELETE", "/api/v1/me/profiles/{id}", "session", "delete a profile"),
    ("PUT", "/api/v1/me/profiles/{id}/treat-day", "session", "treat day: weekday (null = off), meal, favourite; adults only, `asked` where a doctor should be asked first"),
    ("POST", "/api/v1/me/profiles/{id}/treat-day/move", "session", "move the next treat day by up to three days; its own date puts it back"),
    ("GET", "/api/v1/me/profiles/{id}/fasting", "session", "place, method, school of law, voluntary fasts kept, and why to see a doctor first"),
    ("PUT", "/api/v1/me/profiles/{id}/fasting", "session", "save place, method, school of law and voluntary fasts"),
    ("POST", "/api/v1/me/profiles/{id}/labs", "session", "add a lab value (tier: history)"),
    ("DELETE", "/api/v1/me/profiles/{id}/labs/{lab}", "session", "delete a lab value"),
    ("GET", "/api/v1/me/profiles/{id}/medicines", "session", "medicines over the day, with what is recorded among them (tier: medicines)"),
    ("POST", "/api/v1/me/profiles/{id}/medicines", "session", "add a medicine (tier: medicines)"),
    ("PATCH", "/api/v1/me/profiles/{id}/medicines/{row}", "session", "stop (dated) or remove a medicine"),
    ("GET", "/api/v1/me/profiles/{id}/meals", "session", "a day of the meal log with totals vs limits: ?date= (tier: meal_log)"),
    ("POST", "/api/v1/me/profiles/{id}/meals", "session", "log a food: slug, variant, grams, meal, date (tier: meal_log)"),
    ("GET", "/api/v1/me/profiles/{id}/meals/range", "session", "per-day totals and limits passed: ?from= &to= (tier: meal_log + charts_pack)"),
    ("DELETE", "/api/v1/me/profiles/{id}/meals/{entry}", "session", "remove a logged food"),
    ("POST", "/api/v1/me/profiles/{id}/meals/dishes", "session", "log a dish: one of our recipes, or name and parts; servings eaten, meal, date (tier: meal_log)"),
    ("DELETE", "/api/v1/me/profiles/{id}/meals/dishes/{entry}", "session", "remove a logged dish"),
    ("GET", "/api/v1/me/dishes", "session", "own dishes kept in the account, and how many the tier keeps"),
    ("PUT", "/api/v1/me/dishes/{key}", "session", "keep or change a dish under the client's own key (tier: dishes)"),
    ("DELETE", "/api/v1/me/dishes/{key}", "session", "delete a dish; one that is gone is no error"),
    ("GET", "/api/v1/me/profiles/{id}/report/weekly", "session", "seven days of the log: average vs reference, days over, heaviest foods: ?to= (tier: weekly_report)"),
    ("GET", "/api/v1/me/profiles/{id}/shares", "session", "accounts a profile is shared with"),
    ("POST", "/api/v1/me/profiles/{id}/shares", "session", "share a profile (read only) by account email (tier: family_sharing)"),
    ("DELETE", "/api/v1/me/profiles/{id}/shares/{user}", "session", "stop sharing"),
    ("GET", "/api/v1/me/shared", "session", "profiles shared with me"),
    ("GET", "/api/v1/me/shared/{id}/plan", "session", "plan of a shared profile (owner's tier)"),
    ("GET", "/api/v1/me/export", "session", "download my profiles and meal log as JSON (tier: data_export)"),
    ("GET", "/api/v1/me/plan", "session", "personal plan: tier limits, alternatives, medicine checks"),
    ("GET", "/api/v1/medicines/search", "session", "brands and generics by prefix"),
    ("GET", "/api/v1/billing/gateways", "public", "payment methods switched on"),
    ("GET|POST", "/api/v1/billing/return/{id}", "public", "gateway return / IPN: verified server to server"),
    ("POST", "/api/v1/me/checkout", "session", "start a payment: tier, months, gateway"),
    ("GET", "/api/v1/me/payments", "session", "my payments"),
    ("POST", "/api/v1/me/payments/{id}/reference", "session", "manual transfer: the TrxID"),
    ("GET", "/api/v1/admin/gateways", "super admin", "gateways, drivers, which keys are set"),
    ("POST", "/api/v1/admin/gateways", "super admin", "add a gateway (driver, keys sealed with APP_KEY)"),
    ("PATCH", "/api/v1/admin/gateways/{slug}", "super admin", "change a gateway; keys write-only"),
    ("POST", "/api/v1/admin/gateways/{slug}/check", "super admin", "test the gateway's keys"),
    ("GET", "/api/v1/admin/sync-sources", "super admin", "external sync sources (header secrets never shown) and whether APP_KEY is set"),
    ("POST", "/api/v1/admin/sync-sources", "super admin", "add a source: url, method, headers, query, timeout, retries and backoff, schedule"),
    ("POST", "/api/v1/admin/sync-sources/test", "super admin", "one fetch with the form's settings, no retries, nothing saved"),
    ("PATCH", "/api/v1/admin/sync-sources/{slug}", "super admin", "change a source; secret headers write-only (blank keeps)"),
    ("DELETE", "/api/v1/admin/sync-sources/{slug}", "super admin", "delete a source and its runs"),
    ("POST", "/api/v1/admin/sync-sources/{slug}/run", "super admin", "run a source now; answers the finished run"),
    ("GET", "/api/v1/admin/sync-runs", "super admin", "runs history: ?source= &status= &q= &page= &per_page="),
    ("GET", "/api/v1/admin/payments", "admin", "payments: ?status= &gateway= &q= &page="),
    ("PATCH", "/api/v1/admin/payments/{id}", "admin", "approve / reject a manual transfer, record a refund"),
    ("GET", "/api/v1/admin/users", "admin", "accounts: ?q= &role= &tier= &page="),
    ("PATCH", "/api/v1/admin/users/{id}", "admin", "role (super admin), tier, active; an admin account only by a super admin, never your own or the last super admin off"),
    ("GET", "/api/v1/admin/tiers", "admin", "tiers with feature values"),
    ("PATCH", "/api/v1/admin/tiers/{slug}", "super admin", "price, on/off, feature values"),
    ("PATCH", "/api/v1/admin/generics/{slug}/media", "editor", "give a medicine a photo from the media library; media_id 0 clears it"),
    ("GET", "/api/v1/admin/generics", "admin", "generics with conflict counts"),
    ("POST", "/api/v1/admin/generics/{slug}/sync", "admin", "pull the openFDA label for review"),
    ("GET", "/api/v1/admin/medicines", "admin", "brands: ?q= &generic= &page="),
    ("POST", "/api/v1/admin/medicines/import", "admin", "CSV: generic,group,brand,company,strength,form"),
    ("GET", "/api/v1/recipes", "public", "recipes: ?q= &kind= &food= &condition="),
    ("GET", "/api/v1/recipes/{slug}", "public", "a recipe with ingredients (?servings= for how many), steps, the times they name, fit"),
    ("POST", "/api/v1/recipes/figures", "public", "energy and nutrients of a dish from its ingredients; nothing is kept"),
    ("GET", "/api/v1/kitchen/moods", "public", "the moods a dish can be put together for, and the meals there are ways of cooking for"),
    ("POST", "/api/v1/kitchen/idea", "public", "a dish for a mood: mood, kind, minutes, servings, conditions, allergens, without, have, budget, seed, seen; nothing is kept"),
    ("GET", "/api/v1/posts", "public", "articles: ?tag="),
    ("GET", "/api/v1/posts/{slug}", "public", "an article with its sources"),
    ("GET", "/api/v1/admin/recipes", "admin", "recipes, published or not"),
    ("PATCH", "/api/v1/admin/recipes/{slug}", "admin", "publish or hide a recipe"),
    ("DELETE", "/api/v1/admin/recipes/{slug}", "admin", "delete a recipe"),
    ("PATCH", "/api/v1/admin/foods/{slug}", "editor", "change a food: name, category, active"),
    ("DELETE", "/api/v1/admin/foods/{slug}", "admin", "delete a food (its rules, photos, nutrition and meal-log rows go with it)"),
    ("DELETE", "/api/v1/admin/posts/{slug}", "admin", "delete an article"),
    ("GET", "/api/v1/admin/posts", "admin", "articles, published or not"),
    ("PATCH", "/api/v1/admin/posts/{slug}", "admin", "publish or hide an article"),
    ("GET", "/api/v1/admin/modes", "admin", "diet modes, on and off"),
    ("PATCH", "/api/v1/admin/modes/{slug}", "admin", "switch a diet mode on/off or move it"),
    ("GET", "/api/v1/admin/kitchen", "editor", "the moods and ways of cooking a dish is put together from"),
    ("PATCH", "/api/v1/admin/kitchen/moods/{id}", "editor", "switch a mood on or off"),
    ("PATCH", "/api/v1/admin/kitchen/patterns/{id}", "editor", "switch a way of cooking on or off"),
    ("GET", "/api/v1/admin/kitchen/measures", "reviewer", "what a spoon, a cup or a piece weighs, drafts too"),
    ("PATCH", "/api/v1/admin/kitchen/measures/{id}", "reviewer", "a measure's grams, and marking it checked; only then it is shown"),
    ("GET", "/api/v1/admin/treats", "editor", "the favourites of the treat day, the conditions without a rule for each, and who would be left with nothing"),
    ("POST", "/api/v1/admin/treats", "editor", "add a favourite: food, judged_as, is_main, allergens, beside, swap"),
    ("PATCH", "/api/v1/admin/treats/{id}", "editor", "switch a favourite on or off, or give it a new place"),
    ("DELETE", "/api/v1/admin/treats/{id}", "editor", "take a favourite off the list"),
    ("GET", "/api/v1/admin/modes/{slug}/menu", "editor", "the menus of a mode's own meals, and the parts that could leave somebody with nothing"),
    ("POST", "/api/v1/admin/modes/{slug}/menu", "editor", "add a food or recipe to a part of a meal"),
    ("PATCH", "/api/v1/admin/menu-dishes/{id}", "editor", "move a dish within its part (place 0 = the usual dish)"),
    ("DELETE", "/api/v1/admin/menu-dishes/{id}", "editor", "take a dish out of a menu"),
    ("GET", "/api/v1/admin/mode-notes", "medical reviewer", "how each mode fits a condition, pregnancy, age or medicine; drafts first"),
    ("POST", "/api/v1/admin/mode-notes/{kind}/{id}/review", "medical reviewer", "mark a note reviewed and visible: kind condition|caution (needs a source and a named account)"),
    ("GET", "/api/v1/admin/fasting", "editor", "fasting seasons: first day, who published the times, days without times"),
    ("PATCH", "/api/v1/admin/fasting/seasons/{id}", "admin", "the real first day once the moon is seen: first_day, status"),
    ("GET", "/api/v1/admin/fasting/months", "editor", "first days of the lunar months"),
    ("PATCH", "/api/v1/admin/fasting/months/{id}", "admin", "the real first day once the moon is seen; expected neighbours and Ramadan move along"),
    ("GET", "/api/v1/admin/fasting/methods", "editor", "ways to work times out: angle, minutes of care, countries that use it"),
    ("PUT", "/api/v1/admin/fasting/methods/{slug}", "admin", "save a method: name, fajr_angle 10-20, care minutes 0-15"),
    ("GET", "/api/v1/admin/fasting/countries", "editor", "each country's method and whose lunar months it follows"),
    ("PUT", "/api/v1/admin/fasting/countries/{code}", "admin", "set a country's method and moon"),
    ("GET", "/api/v1/admin/fast-days", "editor", "kinds of fast with what the schools of law say"),
    ("PUT", "/api/v1/admin/fast-days/{slug}", "admin", "create or change a kind of fast"),
    ("PUT", "/api/v1/admin/fast-days/{slug}/notes/{madhab}", "admin", "what a school says; shown only with the scholar's name"),
    ("POST", "/api/v1/admin/fasting/times/import", "admin", "CSV district,day,suhoor_ends,fajr,iftar; all districts or nothing, checked against the sun; dry_run only checks"),
    ("GET", "/readyz", "public", "readiness: database (critical), cache, storage"),
    ("GET", "/robots.txt", "public", "crawler rules + sitemap link"),
    ("GET", "/sitemap.xml", "public", "every page, condition and food with en/bn alternates"),
    ("GET", "/api/v1/foods/{slug}", "public", "food detail: verdicts, meals, swaps, sources"),
    ("GET", "/api/v1/admin/catalog", "admin", "raw catalog"),
    ("GET", "/api/v1/admin/options/{kind}", "admin", "picker options: kind foods|conditions|medicines|tiers; ?q= &cursor= &limit= &value= &lang="),
    ("PUT", "/api/v1/admin/food-rules", "admin", "upsert food rule"),
    ("POST", "/api/v1/admin/food-rules/bulk", "editor", "one verdict for many foods of a condition"),
    ("GET", "/api/v1/admin/food-rules/export", "medical reviewer", "rules as CSV or JSON: ?condition= &format=csv|json"),
    ("POST", "/api/v1/admin/food-rules/import", "editor", "import rules from CSV or JSON; dry_run only checks"),
    ("GET", "/api/v1/admin/coverage", "medical reviewer", "per condition: rules, foods with none, uncited, unreviewed, can it ship"),
    ("GET", "/api/v1/admin/audit", "admin", "audit trail: ?action= &q= &page="),
    ("GET", "/api/v1/admin/calendar", "editor", "articles and recipes by day: live, scheduled, draft"),
    ("POST", "/api/v1/admin/tiers/{slug}/preview", "admin", "what saving these feature values would change (saves nothing)"),
    ("GET", "/api/v1/admin/media/usage", "editor", "media used and unused, bytes by source"),
    ("GET", "/api/v1/admin/counts", "editor", "row counts for the admin sidebar: accounts, payments to review, gateways, audit, media"),
    ("GET", "/api/v1/admin/traffic", "admin", "hits per day and busiest routes, last 30 days (no personal data)"),
    ("GET", "/api/v1/admin/plan-mix", "admin", "accounts per tier and role, signups, paid revenue by month"),
    ("DELETE", "/api/v1/admin/food-rules/{id}", "admin", "delete food rule"),
    ("POST", "/api/v1/admin/food-rules/{id}/review", "medical reviewer", "mark a rule reviewed (needs a source and a named account)"),
    ("POST", "/api/v1/admin/conditions/{slug}/review", "medical reviewer", "mark a condition and all its rules reviewed"),
    ("POST", "/api/v1/admin/foods", "admin", "create food"),
    ("PATCH", "/api/v1/admin/conditions/{slug}", "admin", "update condition"),
    ("PUT", "/api/v1/admin/conditions/{slug}/details", "editor", "replace the lines of one part of a condition (about, symptoms, causes, see_doctor, urgent), both languages"),
    ("DELETE", "/api/v1/admin/cache", "admin", "flush catalog cache"),
    ("GET", "/api/v1/admin/media", "admin", "media library"),
    ("POST", "/api/v1/admin/media", "admin", "import media by URL"),
    ("POST", "/api/v1/admin/media/upload", "admin", "dropzone upload"),
    ("DELETE", "/api/v1/admin/media/{id}", "admin", "delete media"),
];
