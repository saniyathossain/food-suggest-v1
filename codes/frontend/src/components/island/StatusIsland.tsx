// The live-status island (islandcn, lib/island): one per app, mounted around everything in App.tsx so any page can start an
// activity. It sits in a fixed slot just under the floating menu bar (the bar keeps the top centre for its links), and it is
// only there while something runs: the resting capsule would be a black shape with nothing to say, so the slot hides once
// the island has gone back to idle (after its dismiss motion). Activities: components/island/*.
// The provider (the activity store) is in the first bundle; the capsule that draws it loads when the browser is idle (IslandSlot).
import { lazy, Suspense, useEffect, useState, type ReactNode } from 'react';
import { IslandProvider } from '@/lib/island/provider';

const Slot = lazy(() => import('./IslandSlot'));

export function StatusIsland({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false);
  useEffect(() => {
    const show = () => setReady(true);
    if (window.requestIdleCallback) {
      const handle = window.requestIdleCallback(show, { timeout: 3000 });
      return () => window.cancelIdleCallback(handle);
    }
    const handle = window.setTimeout(show, 1500);
    return () => window.clearTimeout(handle);
  }, []);
  return (
    <IslandProvider>
      {ready && (
        <Suspense fallback={null}>
          <Slot />
        </Suspense>
      )}
      {children}
    </IslandProvider>
  );
}
