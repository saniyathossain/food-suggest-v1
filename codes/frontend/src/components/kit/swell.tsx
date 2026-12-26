// A headline whose letters grow heavier near the pointer, the way the Allo typeface shows its own axis.
// Each letter is told only its share, from 0 to 1; styles/hero.css says what that does to it. A phone or a reader who asked for less
// motion has plain text. Letters stand in elements of their own, so a screen reader is given the whole line instead.
import { useEffect, useRef } from 'react';
import { cn, reducedMotion } from '@/lib/utils';

/** how far from the pointer a letter still feels it, in px */
const REACH = 190;
/** few enough cuts that the browser draws each once and keeps it */
const CUTS = 9;
const EASE = 0.2;
const THERE = 0.02;

/** a Bangla letter with its vowel signs is one letter */
function lettersOf(text: string, lang: string): string[] {
  if (!('Segmenter' in Intl)) return [text];
  return Array.from(new Intl.Segmenter(lang).segment(text), ({ segment }) => segment);
}

interface Letter {
  node: HTMLElement;
  x: number;
  y: number;
  near: number;
  cut: number;
}

function wear(letter: Letter) {
  const cut = Math.round(letter.near * (CUTS - 1));
  if (cut === letter.cut) return;
  letter.cut = cut;
  if (cut) letter.node.style.setProperty('--share', String(cut / (CUTS - 1)));
  else letter.node.style.removeProperty('--share');
}

function measure(line: HTMLElement): Letter[] {
  const box = line.getBoundingClientRect();
  return Array.from(line.querySelectorAll<HTMLElement>('i'), (node) => {
    const own = node.getBoundingClientRect();
    return { node, x: own.left - box.left + own.width / 2, y: own.top - box.top + own.height / 2, near: 0, cut: 0 };
  });
}

function follow(line: HTMLElement): () => void {
  let letters: Letter[] = [];
  let frame = 0;
  let pointerX = 0;
  let pointerY = 0;
  let isNear = false;
  const step = () => {
    frame = 0;
    let isMoving = false;
    for (const letter of letters) {
      const aim = isNear ? Math.max(0, 1 - Math.hypot(letter.x - pointerX, letter.y - pointerY) / REACH) : 0;
      const way = aim - letter.near;
      letter.near = Math.abs(way) < THERE ? aim : letter.near + way * EASE;
      if (letter.near !== aim) isMoving = true;
      wear(letter);
    }
    if (isMoving) frame = requestAnimationFrame(step);
  };
  const wake = () => {
    if (!frame) frame = requestAnimationFrame(step);
  };
  const move = (event: PointerEvent) => {
    const box = line.getBoundingClientRect();
    pointerX = event.clientX - box.left;
    pointerY = event.clientY - box.top;
    const wasNear = isNear;
    isNear = pointerX > -REACH && pointerY > -REACH && pointerX < box.width + REACH && pointerY < box.height + REACH;
    // where the letters stand at rest is read as the pointer comes near, never between two frames
    if (isNear && !wasNear && letters.every((letter) => letter.cut === 0)) letters = measure(line);
    if (isNear || wasNear) wake();
  };
  const leave = () => {
    isNear = false;
    wake();
  };
  const root = document.documentElement;
  window.addEventListener('pointermove', move, { passive: true });
  root.addEventListener('pointerleave', leave);
  return () => {
    cancelAnimationFrame(frame);
    window.removeEventListener('pointermove', move);
    root.removeEventListener('pointerleave', leave);
  };
}

export function Swell({ text, lang, id, className }: { text: string; lang: string; id?: string | undefined; className?: string | undefined }) {
  const line = useRef<HTMLHeadingElement>(null);
  useEffect(() => {
    if (!line.current || reducedMotion() || !window.matchMedia('(hover: hover) and (pointer: fine)').matches) return undefined;
    return follow(line.current);
  }, [text]);
  return (
    <h1 ref={line} id={id} aria-label={text.replaceAll('\n', ' ')} className={cn('swell', className)}>
      {lettersOf(text, lang).map((letter, index) => (letter.trim() ? <i key={`${index}${letter}`}>{letter}</i> : letter))}
    </h1>
  );
}
