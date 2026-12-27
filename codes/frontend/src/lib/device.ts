// Marks weak devices so CSS can drop expensive effects (blur) while keeping the layout: <html data-strained>. What the browser says about
// the device is read once at the start; a phone that looks strong on paper and still scrolls badly is found by its first scrolls.
interface DeviceHints {
  hardwareConcurrency?: number;
  deviceMemory?: number;
  connection?: { saveData?: boolean; effectiveType?: string };
}

const KEY = 'pathya.strained';
const REMEMBER_MS = 7 * 86_400_000;
/** The first moments after a page opened are busy with other things. */
const SETTLE_MS = 2500;
const SAMPLE = 45;
const SAMPLES = 6;
/** Fewer than 30 pictures a second. */
const LATE_MS = 34;
const TOO_MANY_LATE = 0.25;
/** A pause between two scrolls, or a tab that was put away. */
const PAUSE_MS = 300;

const root = document.documentElement;

function wasStrained(): boolean {
  try {
    return Number(localStorage.getItem(KEY) ?? 0) > Date.now();
  } catch {
    return false;
  }
}

function strain(): void {
  root.dataset.strained = '';
  try {
    localStorage.setItem(KEY, String(Date.now() + REMEMBER_MS));
  } catch {
    // a browser that keeps nothing finds out again next time
  }
}

export function markDeviceStrain(): void {
  const hints = navigator as Navigator & DeviceHints;
  const cores = hints.hardwareConcurrency ?? 8;
  const memory = hints.deviceMemory ?? 8;
  const network = hints.connection;
  const slowNetwork = network?.effectiveType === '2g' || network?.effectiveType === 'slow-2g' || network?.effectiveType === '3g';
  if (cores <= 2 || memory <= 2 || network?.saveData === true || slowNetwork || wasStrained()) root.dataset.strained = '';
}

/** Two slow samples in a row give up the live blur for a week; a device that keeps up is not watched any longer. */
export function watchScrollPace(): void {
  if ('strained' in root.dataset) return;
  let frames = 0;
  let late = 0;
  let samples = 0;
  let slowInARow = 0;
  let before = 0;
  let lastScroll = 0;
  let isRunning = false;

  const judge = (): void => {
    slowInARow = late / frames > TOO_MANY_LATE ? slowInARow + 1 : 0;
    samples += 1;
    frames = 0;
    late = 0;
    if (slowInARow >= 2) strain();
    if (slowInARow >= 2 || samples >= SAMPLES) window.removeEventListener('scroll', onScroll);
  };
  const onFrame = (now: number): void => {
    const took = now - before;
    before = now;
    if (took < PAUSE_MS) {
      frames += 1;
      if (took > LATE_MS) late += 1;
    }
    if (frames >= SAMPLE) judge();
    isRunning = now - lastScroll < PAUSE_MS;
    if (isRunning) requestAnimationFrame(onFrame);
  };
  const onScroll = (): void => {
    lastScroll = performance.now();
    if (isRunning) return;
    isRunning = true;
    before = lastScroll;
    requestAnimationFrame(onFrame);
  };
  window.setTimeout(() => window.addEventListener('scroll', onScroll, { passive: true }), SETTLE_MS);
}
