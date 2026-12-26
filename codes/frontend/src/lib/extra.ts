// A part the page can do without (its notes, a shelf further down). When its code cannot be fetched, without a line for example, the part
// is left out and the page stays; a page's own code is guarded by ErrorBoundary.
import { lazy, type LazyExoticComponent } from 'react';

/** What React's own `lazy` takes. */
type Part = Parameters<typeof lazy>[0] extends () => Promise<{ default: infer Any }> ? Any : never;

const Nothing = () => null;

export function extra<One extends Part>(load: () => Promise<{ default: One }>): LazyExoticComponent<One> {
  return lazy(() => load().catch(() => ({ default: Nothing as unknown as One })));
}
