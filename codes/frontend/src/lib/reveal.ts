// Skeleton to content, for what loads inside a page: when a commit removes a lone bone (.shimmer), what React put in its place settles in (a
// fade and a 6 px rise, siblings 30 ms apart) instead of snapping. A page's own shape does not need it: it melts over the real thing, which
// already stands there (lib/ink.ts). An answer that came before its bone had been seen for 150 ms shows at once. Each bone's light is put in
// step here too, as it starts. Off under reduced motion.
import { inStep } from '@/lib/ink';
import { reducedMotion } from '@/lib/utils';

const BONE = '.shimmer';
/** a bone seen for less than this was a fast answer */
const FAST_MS = 150;
const born = new WeakMap<Element, number>();
const FRAMES: Keyframe[] = [
  { opacity: 0.35, transform: 'translateY(6px)' },
  { opacity: 1, transform: 'none' },
];
const MOST = 16;

function isBone(node: Node): boolean {
  return node instanceof Element && (node.matches(BONE) || node.querySelector(BONE) !== null);
}

/** Whether a lone bone went that had been seen long enough for a change to be noticed. */
function hadBone(node: Node): boolean {
  if (!(node instanceof Element) || node.matches('.bones') || node.querySelector('.bones')) return false;
  const bone = node.matches(BONE) ? node : node.querySelector(BONE);
  return bone !== null && performance.now() - (born.get(bone) ?? performance.now()) >= FAST_MS;
}

function reveal(records: MutationRecord[]): void {
  const emptied = new Set<Node>();
  for (const record of records) {
    if ([...record.removedNodes].some(hadBone)) emptied.add(record.target);
  }
  if (emptied.size === 0) return;
  const fresh: HTMLElement[] = [];
  for (const record of records) {
    if (!emptied.has(record.target)) continue;
    for (const node of record.addedNodes) {
      if (node instanceof HTMLElement && node.isConnected && !isBone(node) && !node.querySelector('.band')) fresh.push(node);
    }
  }
  fresh.slice(0, MOST).forEach((node, index) => {
    node.animate(FRAMES, { duration: 300, delay: Math.min(index, 8) * 30, easing: 'cubic-bezier(0.22, 1, 0.36, 1)', fill: 'backwards' });
  });
}

export function installReveal(root: HTMLElement): void {
  document.addEventListener('animationstart', ({ target, animationName }) => {
    if (animationName !== 'shimmer-sweep' || !(target instanceof HTMLElement)) return;
    born.set(target, performance.now());
    inStep(target);
  });
  if (reducedMotion() || typeof Element.prototype.animate !== 'function') return;
  new MutationObserver(reveal).observe(root, { childList: true, subtree: true });
}
