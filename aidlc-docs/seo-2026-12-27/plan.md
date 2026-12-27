# Being found: plan (2026-12-27)

Depth: feature (one-page inception, then construction). Asked for by the owner on 2026-12-27: "analytics, SEO all koro".

## What was wrong
- `robots.txt` forbade `/api/`. Google draws our pages by running the app, the app asks `/api/` for the words, and Google obeys robots.txt there too:
  it saw empty pages.
- Only pages about one thing had a title and a description of their own. Lists, tools and the front page in English shared one.
- No canonical address, no language alternates in the page, no picture when a link is shared, nothing for a machine to read (structured data).
- The sitemap named Bangla pages only as alternates, and no dates.

## What is built
Everything comes from the server, in the first answer, from the catalogue: a page corrected by the admin is right for a search engine at once.
- **Head of every page**, in the language of the address: title, description, canonical, `hreflang` (en, bn, x-default), Open Graph and Twitter with
  the page's own picture.
- **Structured data** (schema.org, JSON-LD): Recipe with its ingredients, steps and times (no calories: a written recipe has no counted figure yet); Article; a medical web page about a condition or
  a medicine; the breadcrumb of each; the site and who makes it.
- **A page without JavaScript** still says its heading, its summary and where to go on, for the crawlers that run none.
- **robots.txt**: the public API may be read, the personal one, the admin and the sign-in may not. Answers of the API say `noindex`.
- **Sitemap**: both languages as addresses of their own, the day of the last change, and the picture.
- **Not in search**: sign-in, account, admin, cook mode, unknown addresses.
- **Settings** (`docker/.envs/app.env`): `SEO_INDEX=false` keeps a whole test server out of every search engine; `SEO_GOOGLE_VERIFICATION` and
  `SEO_BING_VERIFICATION` prove the site is ours.

## What only the owner can do
A public address with https, then Google Search Console and Bing Webmaster Tools: prove the site, hand in `/sitemap.xml`. Nothing is found before.

## Rules
Structured data says only what the page says. No rating, review or doctor is claimed that is not there.

## Built and checked (2026-12-27)
On the private instance (port 8110). On 8100 since 2026-12-27 17:29. Not committed.

- All 1,142 addresses of the sitemap were fetched: each has its own title, a description, itself as canonical, both languages, a picture, a heading
  without JavaScript and readable structured data (112 recipes, 78 medical pages, 20 articles, breadcrumbs). No two titles are the same.
- Sign-in, account, admin and cook mode say `noindex`; an unknown address answers 404; the API says `noindex`.
- Lighthouse, SEO 100 on every page measured.
- Not checked: how Google itself reads it. That needs the public address and Search Console.
