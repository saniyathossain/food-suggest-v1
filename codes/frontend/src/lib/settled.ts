// "The first screen is up": what is not part of it (moving icons, the status island, the menus' own code, the note and question layers) waits
// for this, so the page's words and its picture have the line and the processor to themselves. It is a second and a half after everything
// asked for so far has arrived, or the reader's first move, whichever comes first: a menu is never asked for before its code is on the way.
import { useEffect, useState } from 'react';

const BREATH_MS = 1500;
const MOVES = ['pointermove', 'pointerdown', 'keydown', 'touchstart', 'wheel'] as const;

let isSettled = false;
const waiting = new Set<() => void>();

function settle(): void {
  if (isSettled) return;
  isSettled = true;
  MOVES.forEach((move) => window.removeEventListener(move, settle));
  waiting.forEach((run) => run());
  waiting.clear();
}

/** Begins the wait. Called once, from main.tsx. */
export function watchFirstScreen(): void {
  MOVES.forEach((move) => window.addEventListener(move, settle, { passive: true }));
  const later = () => window.setTimeout(() => (window.requestIdleCallback ? window.requestIdleCallback(settle, { timeout: 2000 }) : settle()), BREATH_MS);
  if (document.readyState === 'complete') later();
  else window.addEventListener('load', later, { once: true });
}

/** Runs `run` once the first screen is up. Returns how to stop waiting. */
export function whenSettled(run: () => void): () => void {
  if (isSettled) {
    run();
    return () => undefined;
  }
  waiting.add(run);
  return () => waiting.delete(run);
}

/** True once the first screen is up. */
export function useSettled(): boolean {
  const [settled, setSettled] = useState(isSettled);
  useEffect(() => {
    const stop = whenSettled(() => setSettled(true));
    return stop;
  }, []);
  return settled;
}
