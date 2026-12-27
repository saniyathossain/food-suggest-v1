// The phone tab bar draws in while a page is read downwards and comes back on the way up, as in the app (codes/mobile/lib/app/shell.dart).
import { useCallback, useEffect, useRef, useState } from 'react';

/** how far a page goes one way before the bar follows */
const TURN = 28;
/** near the top of a page the bar is always whole */
const TOP = 60;

export function useDrawnIn(path: string): [isSmall: boolean, widen: () => void] {
  const [isSmall, setSmall] = useState(false);
  const last = useRef({ isSmall: false, turnedAt: 0 });
  const turn = useCallback((next: boolean, at: number) => {
    last.current = { isSmall: next, turnedAt: at };
    setSmall(next);
  }, []);
  const widen = useCallback(() => turn(false, window.scrollY), [turn]);
  useEffect(() => {
    widen();
    let frame = 0;
    const read = () => {
      frame = 0;
      const at = window.scrollY;
      if (at < TOP) {
        if (last.current.isSmall) turn(false, at);
        last.current.turnedAt = at;
        return;
      }
      // pulled past the end of the page: Safari springs back, which is not a way up
      if (at + window.innerHeight > document.documentElement.scrollHeight) return;
      const { isSmall: small, turnedAt } = last.current;
      const moved = at - turnedAt;
      if (small ? moved > 0 : moved < 0) last.current.turnedAt = at;
      else if (Math.abs(moved) > TURN) turn(moved > 0, at);
    };
    const onScroll = () => {
      frame ||= requestAnimationFrame(read);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', onScroll);
      cancelAnimationFrame(frame);
    };
  }, [path, turn, widen]);
  return [isSmall, widen];
}
