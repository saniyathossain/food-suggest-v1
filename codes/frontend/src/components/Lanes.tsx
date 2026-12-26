// Verdict lanes: one colour-coded column per verdict (eat more · fine · go easy · avoid), side by side on a wide screen. On a phone one lane is
// open at a time, under a switch that carries each lane's own name and count, so a short lane leaves no empty page beside a long one.
// Every food links to its page.
import { useState, type ReactNode } from 'react';
import { VerdictIcon } from '@/components/icons';
import { verdictColor } from '@/components/Verdict';
import { useI18n } from '@/lib/i18n';
import type { Verdict } from '@/lib/types';
import { cn, tone } from '@/lib/utils';

export type LaneData = { verdict: Verdict; count: number; body: ReactNode };

function Lane({ verdict, count, body, shown }: LaneData & { shown: boolean }) {
  const { translate, num } = useI18n();
  return (
    <section aria-label={translate(`verdict.${verdict}`)} className={cn('surface flex flex-col overflow-hidden rounded-xl', !shown && 'max-md:hidden')} style={tone(verdictColor[verdict])}>
      <header className="tone-soft mb-2 flex min-h-[5.75rem] items-center gap-3 p-4 max-md:min-h-0 max-md:py-3">
        <span className="tile grid size-10 place-items-center rounded-md">
          <VerdictIcon verdict={verdict} size={20} />
        </span>
        <div className="min-w-0 flex-1">
          <h3 className="text-headline">{translate(`verdict.${verdict}`)}</h3>
          <p className="text-footnote text-muted-foreground">{translate(`verdictLead.${verdict}`)}</p>
        </div>
        <span className="numeral text-title-2 font-bold">{num(count)}</span>
      </header>
      <ul className="grid gap-0.5 px-4 pb-4">{body}</ul>
    </section>
  );
}

function LaneSwitch({ lanes, open, onOpen }: { lanes: LaneData[]; open: Verdict; onOpen: (verdict: Verdict) => void }) {
  const { translate, num } = useI18n();
  return (
    <div role="group" aria-label={translate('lanes')} className="lane-switch md:hidden">
      {lanes.map(({ verdict, count }) => (
        <button key={verdict} type="button" aria-pressed={verdict === open} onClick={() => onOpen(verdict)} className="press cursor-pointer" style={tone(verdictColor[verdict])}>
          <b>{num(count)}</b>
          <span>{translate(`verdict.${verdict}`)}</span>
        </button>
      ))}
    </div>
  );
}

export function Lanes({ lanes }: { lanes: LaneData[] }) {
  // the first lane that holds something; a reader's own choice stays
  const [chosen, setChosen] = useState<Verdict | null>(null);
  const open = chosen ?? lanes.find((lane) => lane.count > 0)?.verdict ?? lanes[0]?.verdict ?? 'recommended';
  return (
    <div className="grid gap-3">
      <LaneSwitch lanes={lanes} open={open} onOpen={setChosen} />
      <div className={cn('grid items-start gap-4', lanes.length > 3 ? 'md:grid-cols-2 xl:grid-cols-4' : 'md:grid-cols-3')}>
        {lanes.map((lane) => (
          <Lane key={lane.verdict} {...lane} shown={lane.verdict === open} />
        ))}
      </div>
    </div>
  );
}
