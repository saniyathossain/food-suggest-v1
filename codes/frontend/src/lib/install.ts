// Putting Pathya on the home screen. Chrome and Edge hand over their question (`beforeinstallprompt`), asked when the reader presses the row;
// an iPhone has no such question, so there the row says where the browser keeps it. Nothing is offered once it runs as an app.
import { note } from '@/lib/note';
import { useSyncExternalStore } from 'react';

type Question = Event & { prompt: () => Promise<{ outcome: 'accepted' | 'dismissed' }> };
export type InstallWay = 'ask' | 'share' | null;

let question: Question | null = null;
const listeners = new Set<() => void>();
const tell = (): void => listeners.forEach((listener) => listener());

const isApp = (): boolean => window.matchMedia('(display-mode: standalone)').matches || (navigator as { standalone?: boolean }).standalone === true;
const isApplePhone = (): boolean => /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

export function watchInstall(): void {
  window.addEventListener('beforeinstallprompt', (event) => {
    event.preventDefault();
    question = event as Question;
    tell();
  });
  window.addEventListener('appinstalled', () => {
    note({ name: 'installed' });
    question = null;
    tell();
  });
}

const way = (): InstallWay => {
  if (isApp()) return null;
  if (question) return 'ask';
  return isApplePhone() ? 'share' : null;
};

export const useInstallWay = (): InstallWay =>
  useSyncExternalStore((listener) => {
    listeners.add(listener);
    return () => listeners.delete(listener);
  }, way);

/** Asks the browser's own question; it may be asked once. */
export async function askToInstall(): Promise<void> {
  const asked = question;
  if (!asked) return;
  question = null;
  await asked.prompt();
  tell();
}
