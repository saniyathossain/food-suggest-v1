// A figure on a card: a label with its icon, a large figure, a note, and its share as a slim meter at the foot. Only the water
// the reader drinks stands as water (`isWater`): a canvas drawn by lib/watertank.ts, fetched after the first paint. The figure is always
// there in words. Pass `onPress` for a button, `href` for a link, neither for a plain card.
import { useEffect, useRef, type CSSProperties, type ReactNode } from 'react';
import { Share } from '@/components/charts/Share';
import type { AppIcon } from '@/components/icons';
import { onLink } from '@/lib/router';
import { cn } from '@/lib/utils';
import { PAINTS, type OpenTank } from '@/lib/waterpaints';

export function Water({ share }: { share: number }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const tank = useRef<OpenTank | null>(null);
  const latest = useRef(share);
  useEffect(() => {
    let closed = false;
    void import('@/lib/watertank').then(({ openTank }) => {
      if (closed || canvas.current === null) return;
      tank.current = openTank(canvas.current, latest.current);
    });
    return () => {
      closed = true;
      tank.current?.close();
      tank.current = null;
    };
  }, []);
  useEffect(() => {
    latest.current = share;
    tank.current?.fill(share);
  }, [share]);
  return (
    <canvas ref={canvas} className="water" aria-hidden>
      {PAINTS.map((paint) => (
        <i key={paint} data-paint={paint} />
      ))}
    </canvas>
  );
}

type Props = Readonly<{
  icon: AppIcon;
  label: string;
  figure: ReactNode;
  unit?: ReactNode;
  note?: ReactNode;
  /** how full the card stands, 0 to 1 */
  share: number;
  /** the card's colour, a token such as var(--tone-sky) */
  color: string;
  href?: string | undefined;
  onPress?: (() => void) | undefined;
  /** what a press does, for the button's tooltip and screen readers */
  action?: string | undefined;
  /** a real amount of water stands as water; every other share is a slim meter */
  isWater?: boolean | undefined;
  className?: string | undefined;
}>;

export function Fact({ icon: Glyph, label, figure, unit, note, share, color, href, onPress, action, isWater = false, className }: Props) {
  const inner = (
    <>
      {isWater && <Water share={share} />}
      <span className="fact-label">
        <span>{label}</span>
        <span className="fact-icon" aria-hidden>
          <Glyph size={17} />
        </span>
      </span>
      <span className="fact-figure">
        {figure}
        {unit && <small>{unit}</small>}
      </span>
      {note && <span className="fact-note">{note}</span>}
      {!isWater && <Share share={share} label={null} className="fact-share" />}
      {action && <span className="sr-only">{action}</span>}
    </>
  );
  const shared = { className: cn('fact', className), style: { '--b': color } as CSSProperties, 'data-full': isWater && share > 0.45 ? '' : undefined };
  if (href) return <a href={href} onClick={onLink} {...shared}>{inner}</a>;
  if (onPress) return <button type="button" onClick={onPress} title={action} {...shared} className={cn(shared.className, 'press cursor-pointer text-start')}>{inner}</button>;
  return <div {...shared}>{inner}</div>;
}
