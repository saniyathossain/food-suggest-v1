// A callout of liquid glass: a note beside a cut-out food, whose neck runs to a bead that sits on the food itself. lib/callout.ts finds the
// place and draws the outline, styles/callout.css is the look. Hidden where there is no room beside the food.
import { useEffect, useId, useRef } from 'react';
import { layCallout, type Side } from '@/lib/callout';
import { onLink } from '@/lib/router';

type Props = Readonly<{ side: Side; href: string; title: string; note: string }>;

export function Callout({ side, href, title, note }: Props) {
  const root = useRef<HTMLDivElement>(null);
  const cut = useId();
  useEffect(() => (root.current ? layCallout(root.current, side) : undefined), [side, title, note]);
  return (
    <div ref={root} className="callout" data-side={side}>
      {/* the shade falls round the glass, never under it: the glass must stay clear */}
      <svg aria-hidden className="callout-shade">
        <mask id={cut} maskUnits="userSpaceOnUse" x="-60" y="-60" width="200%" height="300%">
          <rect x="-60" y="-60" width="200%" height="300%" fill="#fff" />
          <path fill="#000" />
        </mask>
        <g mask={`url(#${cut})`}><path /></g>
      </svg>
      <span aria-hidden className="callout-glass" />
      <svg aria-hidden className="callout-rim"><path /><path /></svg>
      <a href={href} onClick={onLink} className="callout-words">
        <b>{title}</b>
        <span>{note}</span>
      </a>
    </div>
  );
}
