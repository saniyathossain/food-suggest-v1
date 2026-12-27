// What the server has said, kept in this tab: shown at once when a page is opened again, asked for again once it is a few minutes old, and never
// more than a tab should hold (every word typed into a search is an address of its own).
const GOOD_MS = 5 * 60_000;
const MOST = 120;

interface Answer { body: unknown; at: number }

const answers = new Map<string, Answer>();

export const peek = <Body>(url: string): Body | undefined => answers.get(url)?.body as Body | undefined;

export const isKept = (url: string): boolean => answers.has(url);

export const isOld = (url: string): boolean => Date.now() - (answers.get(url)?.at ?? 0) > GOOD_MS;

/** Keeps an answer and returns the one to use: the kept one itself when nothing in it changed, so a page is not drawn again for nothing. */
export function keep<Body>(url: string, body: Body): Body {
  const was = answers.get(url);
  const same = was !== undefined && JSON.stringify(was.body) === JSON.stringify(body);
  const now = same ? (was.body as Body) : body;
  // put in again, it is the newest: the first of the map is the one unused for longest
  answers.delete(url);
  answers.set(url, { body: now, at: Date.now() });
  for (const oldest of answers.keys()) {
    if (answers.size <= MOST) break;
    answers.delete(oldest);
  }
  return now;
}

export const forgetAnswers = (): void => answers.clear();
