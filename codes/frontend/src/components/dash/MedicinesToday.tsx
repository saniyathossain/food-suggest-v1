// Today's medicines on the member's page: the four times of the day with what was written down for each, and the way to their own page.
import { Bones } from '@/components/kit/ink';
import { ArrowRight, Pill } from '@/components/icons/page';
import { DayBand } from '@/components/medicine/DayBand';
import { useMyMedicines } from '@/components/medicine/people';
import { buttonClass } from '@/components/ui/button-styles';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { cn } from '@/lib/utils';
import { Pane } from './Pane';

export function MedicinesToday({ profile, className }: Readonly<{ profile: number; className?: string }>) {
  const { translate } = useI18n();
  const { data, previous } = useMyMedicines(profile);
  const mine = data ?? previous;
  const isEmpty = mine?.taking === 0;
  return (
    <Pane icon={Pill} id="medicines-today" title={translate('library.title')} lead={isEmpty ? translate('library.emptyMineLead') : undefined} className={className} aside={<a href="/medicines?part=mine" onClick={onLink} className="dash-more">{translate('library.open')} <ArrowRight size={16} /></a>}>
      {!mine && <Bones className="min-h-52"><span /></Bones>}
      {isEmpty && <a href="/medicines?part=mine#add-medicine" onClick={onLink} className={cn(buttonClass('outline'), 'w-fit')}>{translate('meds.add')}</a>}
      {mine && !isEmpty && <DayBand day={mine.day} />}
    </Pane>
  );
}
