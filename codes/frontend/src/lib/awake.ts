// Keeps the screen on while somebody cooks. The browser lets go of it whenever the tab goes to the back, so it is asked again on return.
import { useEffect, useState } from 'react';
import { useVisible } from '@/lib/visible';

/** Whether the screen is being kept on. */
export function useAwake(): boolean {
  const visible = useVisible();
  const [isHeld, setHeld] = useState(false);
  useEffect(() => {
    if (!visible || !('wakeLock' in navigator)) return;
    let lock: WakeLockSentinel | null = null;
    let live = true;
    navigator.wakeLock.request('screen').then(
      (held) => {
        if (!live) return void held.release();
        lock = held;
        setHeld(true);
        held.addEventListener('release', () => live && setHeld(false));
      },
      () => undefined, // refused, a battery that is nearly empty for example
    );
    return () => {
      live = false;
      setHeld(false);
      void lock?.release();
    };
  }, [visible]);
  return isHeld;
}
