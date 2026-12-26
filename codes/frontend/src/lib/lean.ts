// The food in a tile leans a little away from the pointer, as if it lay behind the glass: one listener for a whole group tells the piece
// under the pointer where it is (--lean-x, --lean-y, each -1 to 1), and CSS does the rest. Nothing on touch, on a strained device or for a
// reader who asked for less motion.
import { useEffect, useRef } from 'react';
import { reducedMotion } from '@/lib/utils';

const isCalm = (): boolean => reducedMotion() || !window.matchMedia('(hover: hover)').matches || 'strained' in document.documentElement.dataset;

function rest(piece: HTMLElement | null) {
  piece?.style.removeProperty('--lean-x');
  piece?.style.removeProperty('--lean-y');
}

/** `selector` names the pieces inside the group that lean. */
export function useLean<Group extends HTMLElement>(selector: string) {
  const group = useRef<Group>(null);
  useEffect(() => {
    const node = group.current;
    if (!node || isCalm()) return;
    let held: HTMLElement | null = null;
    const follow = (event: PointerEvent) => {
      const piece = event.target instanceof Element ? event.target.closest<HTMLElement>(selector) : null;
      if (piece !== held) rest(held);
      held = piece;
      if (!piece) return;
      const box = piece.getBoundingClientRect();
      piece.style.setProperty('--lean-x', (((event.clientX - box.left) / box.width) * 2 - 1).toFixed(2));
      piece.style.setProperty('--lean-y', (((event.clientY - box.top) / box.height) * 2 - 1).toFixed(2));
    };
    const leave = () => {
      rest(held);
      held = null;
    };
    node.addEventListener('pointermove', follow, { passive: true });
    node.addEventListener('pointerleave', leave);
    return () => {
      node.removeEventListener('pointermove', follow);
      node.removeEventListener('pointerleave', leave);
    };
  }, [selector]);
  return group;
}
