// The installed app and reading without a line (public/sw.js). The worker is asked for only once the first screen is up, so it never competes
// with it; then it is told which files the page already has. Leaving and regaining the line is told in one short note.
import { translate, type MessageKey } from '@/lib/i18n';
import { whenSettled } from '@/lib/settled';

const loadedFiles = (): string[] =>
  performance.getEntriesByType('resource').map((entry) => new URL(entry.name)).filter((address) => address.origin === location.origin && address.pathname.startsWith('/assets/')).map((address) => address.pathname);

/** The note layer is its own chunk, here since the first screen came up. */
async function say(key: MessageKey, tone: 'ok' | 'bad'): Promise<void> {
  if (!navigator.serviceWorker.controller) return;
  const { toast } = await import('@/components/kit/toast');
  toast(translate(key), tone);
}

async function start(): Promise<void> {
  await navigator.serviceWorker.register('/sw.js');
  const ready = await navigator.serviceWorker.ready;
  // the other pages' code arrives while the browser is idle (App.tsx): told a little later, so it is in the list
  window.setTimeout(() => ready.active?.postMessage({ files: loadedFiles() }), 8000);
}

export function keepForOffline(): void {
  if (!import.meta.env.PROD || !('serviceWorker' in navigator)) return;
  whenSettled(() => void start().catch(() => undefined));
  window.addEventListener('pathya:kept', () => void say(navigator.onLine === false ? 'app.offline' : 'refused.line', 'bad').catch(() => undefined));
  window.addEventListener('online', () => void say('app.online', 'ok').catch(() => undefined));
}
