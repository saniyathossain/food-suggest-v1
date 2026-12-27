// Tiny fetch layer: in-memory cache + in-flight dedupe, abortable. No client library needed.
import { useEffect, useState } from 'react';
import { ageAnswers, forgetAnswers, forgetOwnAnswers, isKept, isOld, isOwn, keep, peek } from './answers';
import { note } from './note';
import { suspectOutage } from './outage';

export class ApiError extends Error {
  constructor(
    public readonly status: number,
    message: string,
    public readonly fields: Record<string, string> = {},
    /** the API's error code, e.g. "upgrade_required" */
    public readonly code = '',
    /** for upgrade_required: the tier feature that is missing or used up */
    public readonly feature = '',
  ) {
    super(message);
  }
}

const inflight = new Map<string, Promise<unknown>>();
/** Goes up when everything kept is thrown away: what was asked for before that belongs to the past. */
let age = 0;

/** How long a call may take before the page says so. An import or a sync of the admin's works for longer. */
const PATIENCE_MS = 30_000;
const ADMIN_PATIENCE_MS = 180_000;
const patienceFor = (url: string): number => (url.startsWith('/api/v1/admin/') ? ADMIN_PATIENCE_MS : PATIENCE_MS);

const OUTAGE_STATUS = new Set([502, 503, 504]);

async function request<Body>(url: string, init?: RequestInit): Promise<Body> {
  // a write names the reader's language, so a refusal comes back in it; a read carries `lang=` in its address
  const language: Record<string, string> = init?.method ? { 'Accept-Language': document.documentElement.lang } : {};
  const response = await fetch(url, { signal: AbortSignal.timeout(patienceFor(url)), ...init, headers: { 'Content-Type': 'application/json', ...language, ...init?.headers } }).catch((error: unknown) => {
    // given up by the page itself (another question overtook it) is no failure
    if (!init?.signal?.aborted) note({ name: 'call_failed' });
    suspectOutage();
    throw error;
  });
  if (response.status >= 500) note({ name: 'call_failed' });
  if (OUTAGE_STATUS.has(response.status)) suspectOutage(response.headers.get('x-request-id') ?? '');
  if (response.status === 204) return undefined as Body;
  const payload: unknown = await response.json().catch((error: unknown) => {
    // cut off on the way: no answer, and not an empty one either
    if (response.ok) throw error;
    return {};
  });
  if (!response.ok) {
    const body = payload as { error?: string; fields?: Record<string, string>; code?: string; feature?: string };
    throw new ApiError(response.status, body.error ?? response.statusText, body.fields ?? {}, body.code ?? '', body.feature ?? '');
  }
  return payload as Body;
}

export function getJson<Body>(url: string): Promise<Body> {
  return isKept(url) && !isOld(url) ? Promise.resolve(peek<Body>(url) as Body) : ask<Body>(url);
}

/** From the server, once for everybody who wants it at the moment. */
function ask<Body>(url: string): Promise<Body> {
  const pending = inflight.get(url);
  if (pending) return pending as Promise<Body>;
  const asked = age;
  const next = request<Body>(url)
    .then((body) => (asked === age ? keep(url, body) : body))
    .finally(() => {
      if (inflight.get(url) === next) inflight.delete(url);
    });
  inflight.set(url, next);
  return next;
}

/** Warm the cache on hover/focus so navigation feels instant. */
export function prefetch(url: string): void {
  void getJson(url).catch(() => undefined);
}

/** `once` names this one wish: sent again after a lost answer, it is not done twice. */
export async function send<Body>(url: string, method: string, body?: unknown, token?: string, once?: string): Promise<Body> {
  const headers: Record<string, string> = { ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(once ? { 'Idempotency-Key': once } : {}) };
  const answer = await request<Body>(url, { method, headers, ...(body === undefined ? {} : { body: JSON.stringify(body) }) });
  if (method !== 'GET') written(url);
  return answer;
}

const CHANGED = 'pathya.changed';

/** After a write nothing read before it is trusted: a plan made for the old conditions must not show on another page or in another tab. */
function written(url: string): void {
  if (url.startsWith('/api/v1/admin/')) clearCache();
  if (!isOwn(url)) return;
  dropOwn(isMeal(url));
  try {
    localStorage.setItem(CHANGED, `${Date.now()} ${isMeal(url) ? 'meal' : 'profile'}`);
  } catch {
    // storage blocked: the other tabs ask again when somebody comes back to them
  }
}

/** A meal or a kept dish changes the days, their sums and the shelf, not the plan: what was read stays on show while it is asked for again. */
const isMeal = (url: string): boolean => /\/(meals|dishes)(\/|\?|$)/.test(url);

function dropOwn(isMealOnly: boolean): void {
  age += 1;
  for (const url of inflight.keys()) if (isOwn(url)) inflight.delete(url);
  if (isMealOnly) ageAnswers(isOwn);
  else forgetOwnAnswers();
}

window.addEventListener('storage', ({ key, newValue }) => {
  if (key !== CHANGED || newValue === null) return;
  dropOwn(newValue.endsWith('meal'));
  if (!document.hidden) lookAgain();
});

export function clearCache(): void {
  age += 1;
  forgetAnswers();
  inflight.clear();
}

// what the mounted components are showing right now (url -> the hooks that read it), so a language switch can fetch the same
// things in the new language before it swaps the text
const watched = new Map<string, Set<() => void>>();

function watch(url: string, look: () => void): () => void {
  const looking = watched.get(url) ?? new Set();
  watched.set(url, looking.add(look));
  return () => {
    looking.delete(look);
    if (looking.size === 0) watched.delete(url);
  };
}

/** Asks anew for what is on screen and no longer fresh. */
function lookAgain(): void {
  watched.forEach((looking, url) => (!isKept(url) || isOld(url)) && looking.forEach((look) => look()));
}

/** A tab that comes to the front again after a while, also one the browser had put to sleep whole. */
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) lookAgain();
});
window.addEventListener('pageshow', (event) => {
  if (event.persisted) lookAgain();
});

/** The server's word of now for an address on screen, after a write: what stands there stays until it is here. */
export async function refresh(url: string): Promise<void> {
  inflight.delete(url);
  ageAnswers((kept) => kept === url);
  await ask(url);
  watched.get(url)?.forEach((look) => look());
}

/** Fetch everything on screen in language `to` (settles after `wait` ms at the latest), so the switch shows translated text
 *  at once instead of skeletons. Responses are keyed by their `lang=`, so the other language stays cached for switching back. */
export function prepareLanguage(from: string, to: string, wait = 1500): Promise<void> {
  const urls = [...watched.keys()].filter((url) => url.includes(`lang=${from}`)).map((url) => url.replace(`lang=${from}`, `lang=${to}`));
  const fetched = Promise.allSettled(urls.map((url) => getJson(url))).then(() => undefined);
  const timeout = new Promise<void>((resolve) => window.setTimeout(resolve, wait));
  return Promise.race([fetched, timeout]);
}

export interface Resource<Body> { data: Body | undefined; error: ApiError | undefined; loading: boolean }

type Held<Body> = { url: string | null; data: Body | undefined; error: ApiError | undefined };

/**
 * The data for a URL. Data that belongs to another URL is never shown (a new language, a new search): while the new one loads the
 * caller gets `data: undefined, loading: true` and draws its skeleton, so old-language text never lingers. `previous` keeps the last
 * answer for callers that prefer to dim it (a list being filtered).
 */
export function useResource<Body>(url: string | null): Resource<Body> & { previous: Body | undefined } {
  const [held, setHeld] = useState<Held<Body>>(() => ({ url, data: url ? peek<Body>(url) : undefined, error: undefined }));
  const [previous, setPrevious] = useState<Body | undefined>(undefined);
  useEffect(() => {
    if (url === null) return;
    let live = true;
    // what is kept shows at once; when it is old, the server's word takes its place, and a failure leaves it standing
    const look = () => {
      const kept = peek<Body>(url);
      if (kept !== undefined) setHeld({ url, data: kept, error: undefined });
      if (isKept(url) && !isOld(url)) return;
      getJson<Body>(url)
        .then((data) => live && setHeld((now) => (now.url === url && now.data === data && !now.error ? now : { url, data, error: undefined })))
        .catch((error: unknown) => {
          const failure = error instanceof ApiError ? error : new ApiError(0, String(error));
          const isAway = failure.status === 0 || failure.status >= 500;
          if (live && kept === undefined) setHeld((now) => (isAway && now.url === url && now.data !== undefined ? now : { url, data: undefined, error: failure }));
        });
    };
    const release = watch(url, look);
    look();
    return () => {
      live = false;
      release();
    };
  }, [url]);
  useEffect(() => {
    if (held.data !== undefined) setPrevious(held.data);
  }, [held.data]);
  const current = held.url === url;
  const cached = url !== null ? peek<Body>(url) : undefined;
  const data = current ? held.data : cached;
  return { data, error: current ? held.error : undefined, loading: url !== null && data === undefined && !(current && held.error), previous };
}

/** The method and night rule a person chose, for the address; nothing when the country's own is meant. */
const timeRules = (ask: { method: string | null; night: string | null }): string => `${ask.method ? `&method=${encodeURIComponent(ask.method)}` : ''}${ask.night ? `&night=${ask.night}` : ''}`;

export const endpoints = {
  bootstrap: (lang: string) => `/api/v1/bootstrap?lang=${lang}`,
  condition: (slug: string, lang: string) => `/api/v1/conditions/${encodeURIComponent(slug)}?lang=${lang}`,
  foods: (lang: string, q: string, category: string, inSeason = false) =>
    `/api/v1/foods?lang=${lang}&q=${encodeURIComponent(q)}${category ? `&category=${encodeURIComponent(category)}` : ''}${inSeason ? '&season=now' : ''}`,
  plan: (lang: string) => `/api/v1/plan?lang=${lang}`,
  food: (slug: string, lang: string) => `/api/v1/foods/${encodeURIComponent(slug)}?lang=${lang}`,
  placeDots: (zone: string) => `/api/v1/places/dots${zone ? `?zone=${encodeURIComponent(zone)}` : ''}`,
  fasting: (lang: string, ask: { place: string; method: string | null; night: string | null }) => `/api/v1/fasting?lang=${lang}&place=${encodeURIComponent(ask.place)}${timeRules(ask)}`,
  fastCalendar: (lang: string, ask: { place: string | null; method: string | null; night: string | null; madhab: string | null; fasts: string[]; from: string }) =>
    `/api/v1/fasting/calendar?lang=${lang}&from=${ask.from}&days=42&place=${encodeURIComponent(ask.place ?? '')}${timeRules(ask)}${ask.madhab ? `&madhab=${ask.madhab}` : ''}&keep=${ask.fasts.map(encodeURIComponent).join(',')}`,
  recipes: (lang: string) => `/api/v1/recipes?lang=${lang}`,
  moods: (lang: string) => `/api/v1/kitchen/moods?lang=${lang}`,
  idea: (lang: string) => `/api/v1/kitchen/idea?lang=${lang}`,
  dishFigures: (lang: string) => `/api/v1/recipes/figures?lang=${lang}`,
  myDishes: (lang: string) => `/api/v1/me/dishes?lang=${lang}`,
  myDish: (key: string, lang: string) => `/api/v1/me/dishes/${encodeURIComponent(key)}?lang=${lang}`,
  dishMeals: (profile: number) => `/api/v1/me/profiles/${profile}/meals/dishes`,
  searchIndex: (lang: string) => `/api/v1/search-index?lang=${lang}`,
  tiers: (lang: string) => `/api/v1/tiers?lang=${lang}`,
  gateways: (lang: string) => `/api/v1/billing/gateways?lang=${lang}`,
  recipe: (slug: string, lang: string, servings: number | null = null) => `/api/v1/recipes/${encodeURIComponent(slug)}?lang=${lang}${servings === null ? '' : `&servings=${servings}`}`,
  medicine: (slug: string, lang: string) => `/api/v1/library/medicines/${encodeURIComponent(slug)}?lang=${lang}`,
  medicineCheck: (slugs: readonly string[], lang: string) => `/api/v1/library/medicines/check?lang=${lang}&with=${slugs.map(encodeURIComponent).join(',')}`,
  people: (lang: string) => `/api/v1/me/profiles?lang=${lang}`,
  myMedicines: (profile: number, lang: string) => `/api/v1/me/profiles/${profile}/medicines?lang=${lang}`,
  posts: (lang: string) => `/api/v1/posts?lang=${lang}`,
  post: (slug: string, lang: string) => `/api/v1/posts/${encodeURIComponent(slug)}?lang=${lang}`,
};
