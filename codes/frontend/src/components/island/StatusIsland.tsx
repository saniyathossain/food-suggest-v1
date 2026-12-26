// The live-status island (islandcn, lib/island): one per app, mounted around everything in App.tsx so any page can start an
// activity. It sits in a fixed slot just under the floating menu bar (the bar keeps the top centre for its links), and it is
// only there while something runs: the resting capsule would be a black shape with nothing to say, so the slot hides once
// the island has gone back to idle (after its dismiss motion). Activities: components/island/*.
// The provider (the activity store) is in the first bundle; the capsule that draws it loads when the first screen is up (IslandSlot).
import { lazy, Suspense, type ReactNode } from 'react';
import { IslandProvider } from '@/lib/island/provider';
import { useSettled } from '@/lib/settled';

const Slot = lazy(() => import('./IslandSlot'));

export function StatusIsland({ children }: { children: ReactNode }) {
  const ready = useSettled();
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
