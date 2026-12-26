// Cards that stay glide to their new places when a filter or the order changes, instead of jumping there (FLIP): where each card stood inside
// the list is kept after every drawing and compared with the next one, and only a transform runs. New cards come in; cards off the screen
// just stand.
import { useLayoutEffect, useRef, type RefObject } from 'react';
import { reducedMotion } from '@/lib/utils';

const MOVE: KeyframeAnimationOptions = { duration: 420, easing: 'cubic-bezier(0.32, 0.72, 0, 1)' };
const MOST = 30;

type Spot = { left: number; top: number };
type Kept = { width: number; spots: Map<HTMLElement, Spot> };

const isStill = (): boolean => reducedMotion() || 'strained' in document.documentElement.dataset;

function isOnScreen(card: HTMLElement): boolean {
  const { top, bottom } = card.getBoundingClientRect();
  return bottom > 0 && top < window.innerHeight;
}

/** Whether the same cards still stand there in the same order, with at most more of them at the end. */
function isSame(before: Kept, now: Kept): boolean {
  const cards = [...now.spots.keys()];
  return [...before.spots.keys()].every((card, index) => cards[index] === card);
}

function glide(before: Kept, now: Kept, comesInItself: boolean): void {
  for (const [card, to] of now.spots) {
    const from = before.spots.get(card);
    const [left, top] = from ? [from.left - to.left, from.top - to.top] : [0, 0];
    if ((from && left === 0 && top === 0) || (!from && comesInItself) || !isOnScreen(card)) continue;
    const start = from ? { transform: `translate(${left}px, ${top}px)` } : { opacity: 0, transform: 'scale(0.97)' };
    card.animate([start, from ? { transform: 'none' } : { opacity: 1, transform: 'none' }], MOVE);
  }
}

/** A ref for the list whose children are the cards. */
export function useShuffle<List extends HTMLElement>(): RefObject<List | null> {
  const list = useRef<List>(null);
  const kept = useRef<Kept | null>(null);
  useLayoutEffect(() => {
    const host = list.current;
    if (!host) {
      kept.current = null;
      return;
    }
    const cards = Array.from(host.children).slice(0, MOST) as HTMLElement[];
    const now: Kept = { width: host.offsetWidth, spots: new Map(cards.map((card) => [card, { left: card.offsetLeft, top: card.offsetTop }])) };
    const before = kept.current;
    kept.current = now;
    if (before && before.width === now.width && !isSame(before, now) && !isStill()) glide(before, now, host.classList.contains('stagger'));
  });
  return list;
}
