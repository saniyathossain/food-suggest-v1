// Long lists render in batches (24 at a time). The next batches load by themselves twice, before the reader reaches the end (an
// observer 900 px ahead); after that a "Show more" button asks, so the end of the page can be reached. How far the list was open is
// kept with the history entry: coming back finds the same cards and so the same place. A new filter starts from the first batch.
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { ChevronDown, Loader } from '@/components/icons';
import { useI18n } from '@/lib/i18n';

const BY_ITSELF = 2;

/** What this history entry remembers: how many cards were open (`shown`) and where the reader stood (`top`, from lib/router). */
function kept(name: 'shown' | 'top'): number {
  const value = (history.state as Record<string, unknown> | null)?.[name];
  return typeof value === 'number' ? value : 0;
}

/** Back to the list: the browser restores the scroll before the cards are there, so it is done again once they are, one time. */
function returnToPlace(): void {
  const top = kept('top');
  if (top === 0) return;
  history.replaceState({ ...(history.state as object | null), top: 0 }, '');
  window.scrollTo({ top, behavior: 'instant' });
}

export function useReveal<Item>(items: Item[] | undefined, reset: unknown, step = 24) {
  const [count, setCount] = useState(() => Math.max(step, kept('shown')));
  const sentinel = useRef<HTMLDivElement>(null);
  const settled = useRef<unknown>(undefined);
  const isLoaded = items !== undefined;
  useLayoutEffect(() => {
    if (isLoaded) returnToPlace();
  }, [isLoaded]);
  useEffect(() => {
    if (!isLoaded) return;
    // the first list to arrive keeps what the history entry remembers; only a change of filter closes it again
    if (settled.current !== undefined && settled.current !== reset) setCount(step);
    settled.current = reset;
  }, [isLoaded, reset, step]);
  useEffect(() => {
    if (count > step || kept('shown') > step) history.replaceState({ ...(history.state as object | null), shown: count }, '');
  }, [count, step]);
  const total = items?.length ?? 0;
  const more = total > count;
  const byItself = count < step * (1 + BY_ITSELF);
  useEffect(() => {
    const element = sentinel.current;
    if (!element || !more || !byItself || !('IntersectionObserver' in window)) return;
    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) setCount((now) => now + step);
    }, { rootMargin: '900px 0px' });
    observer.observe(element);
    return () => observer.disconnect();
  }, [more, byItself, count, step]);
  return { visible: items?.slice(0, count), more, byItself, sentinel, showMore: () => setCount((now) => now + step), left: Math.max(0, total - count) };
}

export function RevealMore({ more, byItself, sentinel, showMore, left }: { more: boolean; byItself: boolean; sentinel: React.RefObject<HTMLDivElement | null>; showMore: () => void; left: number }) {
  const { translate, num } = useI18n();
  if (!more) return null;
  return (
    <div ref={sentinel} className="mt-6 flex justify-center">
      <button type="button" onClick={showMore} className="press inline-flex h-11 cursor-pointer items-center gap-2 rounded-full border bg-card px-5 text-subhead font-semibold transition-colors hover:bg-muted">
        {byItself ? <Loader size={16} className="animate-spin" /> : <ChevronDown size={16} />} {translate('common.more', { n: num(left) })}
      </button>
    </div>
  );
}
