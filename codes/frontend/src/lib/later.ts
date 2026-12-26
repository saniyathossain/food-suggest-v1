// Parts of a long page below the first screen wait until they are wanted: when they come near, when the reader first moves on the page, or when
// something jumps to them. They then arrive one at a time while the browser is free, so neither the first paint nor the first scroll waits.
type Show = () => void;

const waiting = new Set<Show>();
let isOpen = false;
let isListening = false;
const SIGNS = ['scroll', 'pointerdown', 'keydown', 'wheel', 'touchstart'] as const;

const whenFree = (run: () => void): void => {
  if (window.requestIdleCallback) window.requestIdleCallback(run, { timeout: 400 });
  else window.setTimeout(run, 60);
};

function showNext(): void {
  const next = waiting.values().next().value;
  if (!next) return;
  waiting.delete(next);
  next();
  whenFree(showNext);
}

/** Every waiting part arrives, in page order. */
export function showRest(): void {
  if (isOpen) return;
  isOpen = true;
  SIGNS.forEach((sign) => window.removeEventListener(sign, showRest));
  whenFree(showNext);
}

/** Calls `show` when the rest of the page is wanted. Returns how to stop waiting. */
export function waitForReader(show: Show): () => void {
  if (isOpen) {
    waiting.add(show);
    whenFree(showNext);
  } else {
    waiting.add(show);
    if (!isListening) SIGNS.forEach((sign) => window.addEventListener(sign, showRest, { passive: true, once: true }));
    isListening = true;
  }
  return () => waiting.delete(show);
}
