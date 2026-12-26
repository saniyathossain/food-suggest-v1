// Toasts for actions ("Saved", "Copied", "Water logged"): one small store, one layer near the top of the screen, each toast leaves on
// its own after a few seconds; one that can be undone carries a key and stays longer. role="status" so screen readers hear it without moving focus. CSS only (first-paint safe).
import { useSyncExternalStore } from 'react';
import { Check, CircleAlert } from '@/components/icons/page';
import { cn } from '@/lib/utils';

type Undo = { label: string; run: () => void };
type Toast = { id: number; text: string; tone: 'ok' | 'bad'; undo?: Undo | undefined };

const STAY_MS = 2600;
const STAY_WITH_KEY_MS = 6000;

let toasts: Toast[] = [];
let counter = 0;
const listeners = new Set<() => void>();
const notify = () => listeners.forEach((listener) => listener());

const drop = (id: number) => {
  toasts = toasts.filter((item) => item.id !== id);
  notify();
};

export function toast(text: string, tone: Toast['tone'] = 'ok', undo?: Undo): void {
  counter += 1;
  const id = counter;
  // one key to undo at a time: a second glass replaces the first one's note
  toasts = [...toasts.filter((item) => !undo || !item.undo).slice(-2), { id, text, tone, undo }];
  notify();
  window.setTimeout(() => drop(id), undo ? STAY_WITH_KEY_MS : STAY_MS);
}

const subscribe = (listener: () => void) => {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
};

export function ToastLayer() {
  const list = useSyncExternalStore(subscribe, () => toasts);
  return (
    <div role="status" aria-live="polite" className="pointer-events-none fixed inset-x-0 top-[calc(84px+env(safe-area-inset-top))] z-[60] grid justify-items-center gap-2 px-4">
      {list.map((item) => (
        <p key={item.id} className="glass glass-dense enter-pop flex items-center gap-2.5 rounded-full py-2.5 pl-3 pr-5 text-subhead font-semibold">
          <span className={cn('grid size-6 shrink-0 place-items-center rounded-full text-white', item.tone === 'ok' ? 'bg-recommended' : 'bg-avoid')}>
            {item.tone === 'ok' ? <Check size={14} strokeWidth={2.4} /> : <CircleAlert size={14} />}
          </span>
          {item.text}
          {item.undo && (
            <button
              type="button"
              className="press pointer-events-auto -my-1 -mr-3 h-8 cursor-pointer rounded-full bg-muted px-3 text-footnote font-semibold text-primary"
              onClick={() => {
                item.undo?.run();
                drop(item.id);
              }}
            >
              {item.undo.label}
            </button>
          )}
        </p>
      ))}
    </div>
  );
}
