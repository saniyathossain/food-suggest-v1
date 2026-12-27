// The meal that is near and the timers of a dish on the stove, in an island of its own beside the page (App.tsx, once the first screen is up).
import type { Bootstrap } from '@/lib/types';
import { CookIsland } from './CookIsland';
import { MealIsland } from './MealIsland';
import { StatusIsland } from './StatusIsland';

export default function MealLayer({ boot }: { boot: Bootstrap }) {
  return (
    <StatusIsland>
      <MealIsland boot={boot} />
      <CookIsland />
    </StatusIsland>
  );
}
