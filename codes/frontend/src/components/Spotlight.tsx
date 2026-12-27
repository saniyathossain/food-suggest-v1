// macOS-style Spotlight: ⌘K / Ctrl+K / "/" from anywhere. Pages, conditions and actions are instant; foods come from the API as you
// type. ↑ ↓ to move, Enter to open, Esc to close. A custom overlay (not Radix Dialog), so it writes no <style> element under the
// strict CSP; focus stays in the field (aria-activedescendant), the page behind is inert while it is open.
import { useEffect, useRef, useState, type RefObject } from 'react';
import { Search } from '@/components/icons';
import { CornerDownLeft, X } from '@/components/icons/page';
import { remember, useHits, type Hit } from '@/components/spotlightHits';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap } from '@/lib/types';
import { cn, tone } from '@/lib/utils';

function useInert(open: boolean) {
  useEffect(() => {
    const roots = [...document.querySelectorAll<HTMLElement>('#root > :not([data-spotlight])')];
    roots.forEach((node) => (node.inert = open));
    return () => roots.forEach((node) => (node.inert = false));
  }, [open]);
}

/** The height left above a phone's keyboard, kept in --room: the keyboard covers the page without making it smaller. */
function useRoomAboveKeys(pane: RefObject<HTMLElement | null>) {
  useEffect(() => {
    const seen = window.visualViewport;
    if (!seen) return;
    const measure = () => pane.current?.style.setProperty('--room', `${Math.round(seen.height)}px`);
    measure();
    seen.addEventListener('resize', measure);
    return () => seen.removeEventListener('resize', measure);
  }, [pane]);
}

function HitRow({ hit, index, active, onHover, onChoose }: { hit: Hit; index: number; active: boolean; onHover: () => void; onChoose: () => void }) {
  return (
    <button
      type="button"
      id={`spot-${hit.id}`}
      role="option"
      aria-selected={active}
      data-index={index}
      onMouseMove={onHover}
      onClick={onChoose}
      className={cn('flex w-full cursor-pointer items-center gap-3 rounded-lg px-3 py-2.5 text-left transition-colors', active ? 'chosen' : 'hover:bg-accent')}
    >
      <span className={cn('grid size-9 shrink-0 place-items-center rounded-md', hit.tone ? 'tile' : 'bg-accent')} style={hit.tone ? tone(hit.tone) : undefined}>
        {hit.icon}
      </span>
      <span className="grid min-w-0 flex-1">
        <strong className="truncate text-callout font-semibold">{hit.label}</strong>
        {hit.hint && <small className="truncate text-footnote text-muted-foreground">{hit.hint}</small>}
      </span>
      {active && <CornerDownLeft size={16} />}
    </button>
  );
}

export function Spotlight({ boot, onClose }: { boot: Bootstrap | undefined; onClose: () => void }) {
  const { translate } = useI18n();
  const [query, setQuery] = useState('');
  const [active, setActive] = useState(0);
  const list = useRef<HTMLDivElement>(null);
  const field = useRef<HTMLInputElement>(null);
  const pane = useRef<HTMLDivElement>(null);
  useRoomAboveKeys(pane);
  const hits = useHits(boot, query, true);
  useInert(true);
  // the key that opened the search gets the focus back when it closes
  const [opener] = useState(() => document.activeElement);
  useEffect(() => () => void window.setTimeout(() => {
    if (opener instanceof HTMLElement && opener.isConnected && document.activeElement === document.body) opener.focus({ preventScroll: true });
  }), [opener]);
  useEffect(() => {
    setActive(0);
  }, [query]);
  // a block body: scrollIntoView returns a Promise in current Chrome, and an effect must return nothing or a cleanup function
  useEffect(() => {
    list.current?.querySelector<HTMLElement>(`[data-index="${active}"]`)?.scrollIntoView({ block: 'nearest' });
  }, [active]);

  const choose = (hit: Hit | undefined) => {
    if (!hit) return;
    remember(hit.label);
    onClose();
    hit.run();
  };
  const keys: Record<string, () => void> = {
    ArrowDown: () => setActive((index) => Math.min(index + 1, hits.length - 1)),
    ArrowUp: () => setActive((index) => Math.max(index - 1, 0)),
    Enter: () => choose(hits[active]),
    Escape: onClose,
  };
  // under a finger: the first press empties the field, the next one closes
  const onCross = () => {
    if (!query) return onClose();
    setQuery('');
    field.current?.focus();
  };
  let lastGroup = '';
  return (
    <div ref={pane} data-spotlight className="anim-fade fixed inset-0 z-50 bg-black/25 px-3 pt-[max(0.75rem,env(safe-area-inset-top))] sm:pt-[12vh]" onMouseDown={onClose}>
      <div role="dialog" aria-modal="true" aria-label={translate('spotlight.title')} className="glass glass-dense anim-dialog mx-auto flex max-h-[calc(var(--room,100dvh)-1.5rem-env(safe-area-inset-top))] w-full max-w-[640px] flex-col overflow-hidden rounded-2xl" onMouseDown={(event) => event.stopPropagation()}>
        <label className="flex items-center gap-3 border-b px-5 py-4 pointer-coarse:py-2 pointer-coarse:pr-2">
          <Search size={24} className="text-muted-foreground" />
          <input
            ref={field}
            autoFocus
            enterKeyHint="go"
            autoComplete="off"
            autoCorrect="off"
            spellCheck={false}
            value={query}
            placeholder={translate('spotlight.placeholder')}
            aria-label={translate('spotlight.title')}
            aria-controls="spotlight-results"
            aria-activedescendant={hits[active] ? `spot-${hits[active].id}` : undefined}
            onChange={(event) => setQuery(event.target.value)}
            onKeyDown={(event) => {
              const act = keys[event.key];
              if (!act) return;
              event.preventDefault();
              act();
            }}
            className="min-w-0 flex-1 bg-transparent text-title-3 outline-none placeholder:text-faint-foreground"
          />
          <kbd className="rounded-md border bg-card px-2 py-0.5 text-caption font-semibold text-muted-foreground pointer-coarse:hidden">esc</kbd>
          <button type="button" onClick={onCross} aria-label={translate(query ? 'list.clearSearch' : 'kit.dialog.close')} className="hidden size-11 shrink-0 place-items-center pointer-coarse:grid">
            <span className="grid size-7 place-items-center rounded-full bg-accent text-muted-foreground"><X size={14} /></span>
          </button>
        </label>
        <div id="spotlight-results" ref={list} role="listbox" aria-label={translate('spotlight.title')} className="min-h-0 flex-1 overflow-y-auto sm:max-h-[min(60vh,460px)] overscroll-contain p-2">
          {hits.every((hit) => hit.id === 'locked') && <p className="px-3 py-8 text-center text-subhead text-muted-foreground">{translate('spotlight.none')}</p>}
          {hits.map((hit, index) => {
            const heading = hit.group !== lastGroup ? hit.group : null;
            lastGroup = hit.group;
            return (
              <div key={hit.id} role="presentation">
                {heading && <p aria-hidden className="px-3 pb-1 pt-3 text-footnote font-semibold text-muted-foreground">{heading}</p>}
                <HitRow hit={hit} index={index} active={index === active} onHover={() => setActive(index)} onChoose={() => choose(hit)} />
              </div>
            );
          })}
        </div>
        <p className="hidden gap-3 border-t px-5 py-2.5 text-caption text-muted-foreground sm:flex">
          <span>↑ ↓ {translate('spotlight.move')}</span>
          <span>↵ {translate('spotlight.open')}</span>
          <span>⌘K {translate('spotlight.toggle')}</span>
        </p>
      </div>
    </div>
  );
}
