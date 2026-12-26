// Tells a pane that it has come into view, once: <… data-seen="no"> until then, "yes" after. A graph waits for it to draw itself (styles/graphs.css).
// One observer for all of them; without one, or before it answers for a pane, nothing stays hidden for long.
let eye: IntersectionObserver | undefined;

function watcher(): IntersectionObserver {
  eye ??= new IntersectionObserver((entries) => {
    for (const { isIntersecting, target } of entries) {
      if (!isIntersecting) continue;
      (target as HTMLElement).dataset.seen = 'yes';
      eye?.unobserve(target);
    }
  }, { rootMargin: '0px 0px -12% 0px' });
  return eye;
}

/** As a ref on the pane. */
export function whenSeen(pane: HTMLElement | null): (() => void) | undefined {
  if (!pane || !('IntersectionObserver' in window)) return undefined;
  pane.dataset.seen = 'no';
  watcher().observe(pane);
  return () => eye?.unobserve(pane);
}
