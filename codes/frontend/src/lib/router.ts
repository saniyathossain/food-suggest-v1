// 40-line history router: no dependency, works with the API's SPA fallback. It also tells the page transition (styles/glass.css)
// which way the reader is going: <html data-nav> is "deeper" (list → detail), "shallower" (detail → list, back), "next" or
// "before" (along the links of the bars) or "peer".
import { useSyncExternalStore } from 'react';
import { showRest } from '@/lib/later';

const listeners = new Set<() => void>();
const notify = () => listeners.forEach((listener) => listener());

/** How deep a path sits in the journey: Today 0, a section 1, one thing inside a section 2. */
export function depthOf(path: string): number {
  const clean = path.split('?')[0] ?? path;
  if (clean === '/' || clean === '') return 0;
  if (/^\/(recipe\/[^/]+|recipes\/idea)\/cook$/.test(clean)) return 3;
  return /^\/(condition|food|recipes?|read|medicines)\/[^/]+/.test(clean) || /^\/(welcome|reset)/.test(clean) ? 2 : 1;
}

let previous = location.pathname;
let inApp = false;
const doc = document as Document & { startViewTransition?: (callback: () => void | Promise<void>) => { finished: Promise<void> } };
export const calm = (): boolean => matchMedia('(prefers-reduced-motion: reduce)').matches;

/** The order of the links in the bars: a page further along comes in from that side. */
const ORDER = ['/', '/plan', '/planner', '/foods', '/recipes', '/read', '/medicines', '/fasting', '/tools/bmi'];

function direction(from: string, to: string): 'deeper' | 'shallower' | 'next' | 'before' | 'peer' {
  const [left, right] = [ORDER.indexOf(from), ORDER.indexOf(to.split(/[?#]/)[0] ?? to)];
  if (left >= 0 && right >= 0 && left !== right) return right > left ? 'next' : 'before';
  const [a, b] = [depthOf(from), depthOf(to)];
  return b > a ? 'deeper' : b < a ? 'shallower' : 'peer';
}

const ARRIVE_MS = 260;

/** Settles once the new page has drawn its picture; a page that takes longer opens without waiting for it. */
async function arrived(): Promise<void> {
  const limit = performance.now() + ARRIVE_MS;
  while (!document.querySelector('.hero-shot') && performance.now() < limit) await new Promise((resolve) => window.setTimeout(resolve, 16));
}

/** The picture of the card that was pressed travels to the page it opens: only the card carries the name before the change, only the new
 * page's `.hero-shot` after it (styles/stage.css), so the two never meet. */
function carry(shot: HTMLElement | null, change: () => void): { change: () => void | Promise<void>; done: () => void } {
  if (!shot) return { change, done: () => undefined };
  const root = document.documentElement;
  shot.style.viewTransitionName = 'shot';
  return {
    change: () => {
      shot.style.viewTransitionName = '';
      root.dataset.shot = '';
      change();
      return arrived();
    },
    done: () => delete root.dataset.shot,
  };
}

/** Run a route change inside a view transition, tagged with its direction. */
function transition(to: string, change: () => void, shot: HTMLElement | null = null): void {
  document.documentElement.dataset.nav = direction(previous, to);
  previous = to.split(/[?#]/)[0] ?? to;
  if (doc.startViewTransition && !calm()) {
    const carried = carry(shot, change);
    void doc.startViewTransition(carried.change).finished.finally(carried.done);
    return;
  }
  change();
}

// back and forward: the browser puts the scroll back where it was (history.scrollRestoration 'auto'); a new page starts at the top
window.addEventListener('popstate', () => transition(location.pathname, notify));

const PART_WAIT_MS = 3000;
const PART_LOOK_MS = 60;

/** Scrolls to the part an address names after `#`, as soon as it is on the page (the lower parts of a long page arrive on demand). */
export function goToPart(id: string): void {
  if (!id) return;
  showRest();
  const limit = performance.now() + PART_WAIT_MS;
  const look = () => {
    const part = document.getElementById(id);
    if (part) (part.closest('section') ?? part).scrollIntoView({ behavior: calm() ? 'auto' : 'smooth', block: 'start' });
    else if (performance.now() < limit) window.setTimeout(look, PART_LOOK_MS);
  };
  look();
}

export function navigate(to: string, shot: HTMLElement | null = null): void {
  const [address = '', part = ''] = to.split('#');
  if (part && (address === '' || address === location.pathname + location.search)) {
    history.replaceState(history.state, '', `#${part}`);
    goToPart(part);
    return;
  }
  if (address === location.pathname + location.search) return;
  inApp = true;
  // where the reader stood goes with the entry they leave: a long list puts them back there (components/kit/reveal.tsx)
  history.replaceState({ ...(history.state as object | null), top: window.scrollY }, '');
  transition(to, () => {
    history.pushState(null, '', to);
    notify();
    window.scrollTo({ top: 0, behavior: 'instant' as ScrollBehavior });
    window.dispatchEvent(new Event('pathya:navigate'));
    goToPart(part);
  }, shot);
}

/** Back where the reader came from when that was inside the app; otherwise up to `parent` (a deep link has no history to go back to). */
export function goBack(parent: string): void {
  if (inApp && history.length > 1) history.back();
  else navigate(parent);
}

export function usePath(): string {
  return useSyncExternalStore(
    (listener) => {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    () => location.pathname,
  );
}

export function match(pattern: string, path: string): Record<string, string> | null {
  const names: string[] = [];
  const source = pattern.replace(/:([a-z]+)/g, (_, name: string) => {
    names.push(name);
    return '([^/]+)';
  });
  const found = new RegExp(`^${source}/?$`).exec(path);
  if (!found) return null;
  return Object.fromEntries(names.map((name, index) => [name, decodeURIComponent(found[index + 1] ?? '')]));
}

/** Anchor that routes client-side (keeps cmd-click / middle-click working). */
export function onLink(event: React.MouseEvent<HTMLAnchorElement>): void {
  if (event.metaKey || event.ctrlKey || event.shiftKey || event.button !== 0) return;
  event.preventDefault();
  navigate(event.currentTarget.getAttribute('href') ?? '/', event.currentTarget.querySelector<HTMLElement>('[data-shot]'));
}
