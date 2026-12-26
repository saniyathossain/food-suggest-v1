// The live-status island (islandcn, lib/island) over the parts that have something to say in it: the meal that is near (MealLayer, every page)
// and the admin's jobs and uploads. It sits in a fixed slot just under the floating menu bar (the bar keeps the top centre for its links), and
// it is only there while something runs: the resting capsule would be a black shape with nothing to say, so the slot hides once the island has
// gone back to idle. Neither is in the first bundle.
import type { ReactNode } from 'react';
import { IslandProvider } from '@/lib/island/provider';
import IslandSlot from './IslandSlot';

export function StatusIsland({ children }: { children: ReactNode }) {
  return (
    <IslandProvider>
      <IslandSlot />
      {children}
    </IslandProvider>
  );
}
