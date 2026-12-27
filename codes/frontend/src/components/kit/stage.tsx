// The opening pane of a list page: what the page is in a headline of two inks, one figure counted from the list with its share as a slim
// meter, up to three smaller counts in one line, and at the side a plate with real dishes from that list, cut by the pane's edge.
import type { ReactNode } from 'react';
import { Share } from '@/components/charts';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { tone } from '@/lib/utils';
import { Cutout } from '@/components/kit/cutout';
import { Photo } from '@/components/kit/photo';

export type StageRow = { label: string; part: number };
export type StageDish = { href: string; name: string; src: string };

type Props = Readonly<{
  color: string;
  title: string;
  /** the second half of the headline, in the accent */
  soft: string;
  lead: string;
  /** what `part` counts, and how many there are in all; undefined while the list loads or when it could not: no number is claimed then */
  caption: string;
  part: number | undefined;
  total: number;
  rows: StageRow[];
  plate: ReactNode;
}>;

/** Up to three cut-out foods laid on the plate, each a link to its page. */
export function PlateOfFoods({ dishes }: { dishes: StageDish[] }) {
  return (
    <div className="stage-plate">
      {dishes.slice(0, 3).map((dish) => (
        <a key={dish.href} href={dish.href} onClick={onLink} aria-label={dish.name} title={dish.name} className="stage-food">
          <Cutout src={dish.src} ratio="1 / 1" sizes="190px" />
        </a>
      ))}
    </div>
  );
}

const DAY_MS = 86_400_000;

/** A different picture from the list each day, the same one all day. */
export function ofToday<Item>(items: Item[]): Item | undefined {
  return items[Math.floor(Date.now() / DAY_MS) % Math.max(1, items.length)];
}

/** One photo served on the plate, with its name under it. */
export function PlateOfPhoto({ dish }: { dish: StageDish | undefined }) {
  return (
    <div className="stage-plate">
      {dish && (
        <a href={dish.href} onClick={onLink} aria-label={dish.name} title={dish.name} className="stage-served group">
          <Photo src={dish.src} ratio="1 / 1" sizes="320px" zoom className="size-full rounded-full" />
        </a>
      )}
    </div>
  );
}

export function Stage({ color, title, soft, lead, caption, part, total, rows, plate }: Props) {
  const { translate, num } = useI18n();
  return (
    <header className="surface stage" style={tone(color)}>
      <h1>
        {title} <span className="soft">{soft}</span>
      </h1>
      <p className="stage-lead">{lead}</p>
      <div className="stage-count">
        <p className="stage-figure">
          {part === undefined ? '–' : num(part)}
          {part !== undefined && <small>{translate('numbers.of', { n: num(total) })}</small>}
        </p>
        <p className="text-subhead text-muted-foreground">{caption}</p>
        <Share share={total > 0 ? (part ?? 0) / total : 0} label={caption} className="mt-2.5" />
      </div>
      <ul className="stage-rows">
        {rows.map((row) => (
          <li key={row.label}>
            <b>{part === undefined ? '–' : num(row.part)}</b> <span>{row.label}</span>
          </li>
        ))}
      </ul>
      {plate}
    </header>
  );
}
