// The island's drawing half: the capsule and its springs (lib/island/surface, islandcn), hidden while there is nothing in it.
import { Island, useIsland } from '@/lib/island';
import { usePrefs } from '@/lib/prefs';

// the page colour behind it in dark mode (tokens.css --background), so the engine draws the keyline at the right strength
const DARK_PAGE = '#0f0d16';

export default function IslandSlot() {
  const { presentation } = useIsland();
  const { theme } = usePrefs();
  return (
    <div className="island-slot" data-idle={presentation === 'idle' || undefined} aria-hidden={presentation === 'idle' || undefined}>
      {theme === 'dark' ? <Island backdrop={DARK_PAGE} /> : <Island />}
    </div>
  );
}
