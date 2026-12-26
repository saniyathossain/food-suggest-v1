import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import App from '@/App';
import { ErrorBoundary } from '@/components/ErrorBoundary';
import { installChrome } from '@/lib/chrome';
import { markDeviceStrain } from '@/lib/device';
import { loadLanguage } from '@/lib/i18n';
import { watchInstall } from '@/lib/install';
import { keepForOffline } from '@/lib/offline';
import { readPrefs } from '@/lib/prefs';
import { installReveal } from '@/lib/reveal';
import { banglaFontReady, warmOtherLanguage } from '@/lib/warm';
import { watchFirstScreen } from '@/lib/settled';
import { watchForNewBuild } from '@/lib/stale';
import '@/index.css';

watchForNewBuild();

// the browser's own confirm / alert / prompt are blocked: the app asks with its own dialogs (lib/confirm.ts); a stray call is logged and answers "no"
for (const name of ['alert', 'confirm', 'prompt'] as const) {
  Object.defineProperty(window, name, {
    configurable: false,
    value: () => {
      console.error(`window.${name} is blocked: use confirmDialog() or notice() from lib/confirm`);
      return name === 'alert' ? undefined : name === 'prompt' ? null : false;
    },
  });
}

markDeviceStrain();
watchFirstScreen();
installChrome();
watchInstall();
keepForOffline();
const root = document.getElementById('root');
const RETRY_MS = 3000;
const wait = (ms: number) => new Promise<void>((resolve) => window.setTimeout(resolve, ms));

/** The reader's words are there before the first render (never a flash of the other language). When their file cannot be had, the other
 * language does; with neither, the start screen stays and asks again. */
async function wordsReady(): Promise<void> {
  const lang = readPrefs().lang;
  const words = loadLanguage(lang).catch(() => loadLanguage(lang === 'bn' ? 'en' : 'bn'));
  try {
    await Promise.all([words, lang === 'bn' ? banglaFontReady() : undefined]);
  } catch {
    await wait(RETRY_MS);
    await wordsReady();
  }
}
if (root) void wordsReady().then(() => render(root));

function render(root: HTMLElement): void {
  installReveal(root);
  warmOtherLanguage();
  createRoot(root).render(
    <StrictMode>
      <ErrorBoundary>
        <App />
      </ErrorBoundary>
    </StrictMode>,
  );
}
