// The pill tab bar of the sync page (the reference's top rail): a dark track, and one white raised pill that glides under the chosen tab.
// The glider is positioned from the tab's measured box and moves with a CSS transition, so a second click mid-glide re-targets from where
// the pill is now. Arrow keys, Home and End move between tabs (roving tabindex); no first-paint animation; reduced motion snaps.
import { useCallback, useEffect, useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import { useI18n } from '@/lib/i18n';

export type SyncTab = { key: string; label: string; count?: number | undefined; icon?: ReactNode };
type Props = { tabs: SyncTab[]; value: string; onChange: (key: string) => void; label: string; idPrefix: string };

export function SyncTabs({ tabs, value, onChange, label, idPrefix }: Props) {
  const { num } = useI18n();
  const track = useRef<HTMLDivElement>(null);
  const buttons = useRef<Record<string, HTMLButtonElement | null>>({});
  const [box, setBox] = useState<{ left: number; width: number } | null>(null);
  const [ready, setReady] = useState(false);
  const measure = useCallback(() => {
    const chosen = buttons.current[value];
    if (chosen) setBox({ left: chosen.offsetLeft, width: chosen.offsetWidth });
  }, [value]);
  useLayoutEffect(measure, [measure, tabs.length, tabs.map((tab) => `${tab.label}${tab.count ?? ''}`).join('|')]);
  useEffect(() => {
    const frame = requestAnimationFrame(() => setReady(true));
    const watch = new ResizeObserver(measure);
    if (track.current) watch.observe(track.current);
    return () => {
      cancelAnimationFrame(frame);
      watch.disconnect();
    };
  }, [measure]);
  const move = (event: React.KeyboardEvent, at: number) => {
    const last = tabs.length - 1;
    const next = event.key === 'ArrowRight' ? (at + 1) % tabs.length : event.key === 'ArrowLeft' ? (at - 1 + tabs.length) % tabs.length : event.key === 'Home' ? 0 : event.key === 'End' ? last : -1;
    const target = tabs[next];
    if (!target) return;
    event.preventDefault();
    onChange(target.key);
    buttons.current[target.key]?.focus();
  };
  return (
    <div ref={track} role="tablist" aria-label={label} className="sw-tabs">
      {box && <span aria-hidden className="sw-glider" data-ready={ready || undefined} style={{ width: box.width, transform: `translateX(${box.left}px)` }} />}
      {tabs.map((tab, at) => (
        <button
          key={tab.key}
          ref={(node) => { buttons.current[tab.key] = node; }}
          type="button"
          role="tab"
          id={`${idPrefix}-tab-${tab.key}`}
          aria-selected={tab.key === value}
          aria-controls={`${idPrefix}-panel-${tab.key}`}
          tabIndex={tab.key === value ? 0 : -1}
          className="sw-tab press"
          onClick={() => onChange(tab.key)}
          onKeyDown={(event) => move(event, at)}
        >
          {tab.icon}
          {tab.label}
          {tab.count !== undefined && <span className="sw-tab-count">{num(tab.count)}</span>}
        </button>
      ))}
    </div>
  );
}
