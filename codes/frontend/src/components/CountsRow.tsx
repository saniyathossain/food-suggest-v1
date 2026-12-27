// The answer about passing the counts on, to change it later: a row of the menu. Nothing is there while there is no other service.
import { ChartLine } from '@/components/icons/page';
import { answerCounts, useCountsAnswer } from '@/lib/countsanswer';
import { useI18n } from '@/lib/i18n';

export function CountsRow({ className }: Readonly<{ className: string }>) {
  const { translate } = useI18n();
  const asked = useCountsAnswer();
  if (!asked) return null;
  const isYes = asked.answer === 'yes';
  return (
    <button type="button" role="switch" aria-checked={isYes} onClick={() => answerCounts(isYes ? 'no' : 'yes')} className={className}>
      <ChartLine size={18} /> <span className="text-start">{translate(isYes ? 'counts.isOn' : 'counts.isOff', { service: asked.service })}</span>
    </button>
  );
}
