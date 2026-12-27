// Counting on the website: it draws nothing, except once the quiet question whether the counts may be passed on (lib/countsanswer.ts). It comes
// after the first screen, so it is never part of what a page is measured by.
import { useEffect } from 'react';
import { ChartLine } from '@/components/icons/page';
import { Button } from '@/components/ui/button';
import { screenOf, startCounting } from '@/lib/counting';
import { answerCounts, useCountsAnswer } from '@/lib/countsanswer';
import { useI18n } from '@/lib/i18n';
import { note } from '@/lib/note';
import { usePath } from '@/lib/router';

export default function Counting() {
  const { translate } = useI18n();
  const path = usePath();
  const asked = useCountsAnswer();
  const screen = screenOf(path);
  useEffect(() => startCounting(path), []); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    if (screen) note({ name: 'screen', screen });
  }, [path, screen]);
  if (asked?.answer !== 'open' || screen === undefined || screen === 'cook') return null;
  return (
    <aside aria-label={translate('counts.title')} className="counts-ask glass glass-dense anim-drop">
      <ChartLine size={20} className="mt-0.5 shrink-0 text-muted-foreground" />
      <div className="grid gap-3">
        <p className="text-subhead">{translate('counts.ask', { service: asked.service })}</p>
        <div className="flex flex-wrap gap-2">
          <Button size="sm" variant="outline" onClick={() => answerCounts('no')}>{translate('counts.no')}</Button>
          <Button size="sm" variant="outline" onClick={() => answerCounts('yes')}>{translate('counts.yes')}</Button>
        </div>
      </div>
    </aside>
  );
}
