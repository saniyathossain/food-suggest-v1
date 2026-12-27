// How suhoor and iftar are worked out outside Bangladesh: the country's usual method or another, and, far north, what stands in for first
// light on nights that never get dark. In Bangladesh there is nothing to choose, so nothing is shown.
import { Heading } from '@/components/kit/heading';
import { Clock } from '@/components/icons/page';
import { Label } from '@/components/ui/label';
import { Select } from '@/components/ui/select';
import { useI18n } from '@/lib/i18n';
import type { FastCalendar, FastingChoiceInput, NightRule } from '@/lib/types';

const RULES: NightRule[] = ['middle', 'seventh'];

type Props = Readonly<{ calendar: FastCalendar; choice: FastingChoiceInput; onChange: (patch: Partial<FastingChoiceInput>) => void }>;

export function TimeRules({ calendar, choice, onChange }: Props) {
  const { translate, num } = useI18n();
  if (!calendar.place || calendar.methods.length < 2) return null;
  return (
    <section aria-labelledby="fasting-rules" className="grid gap-4">
      <div className="grid gap-1">
        <Heading icon={Clock} as="h2" id="fasting-rules" className="text-title-2">{translate('places.rules')}</Heading>
        <p className="max-w-[62ch] text-subhead text-muted-foreground">{translate('places.rulesLead')}</p>
      </div>
      <div className="grid max-w-md gap-1.5">
        <Label htmlFor="fasting-method">{translate('places.method')}</Label>
        <Select id="fasting-method" aria-label={translate('places.method')} value={choice.method ?? ''} onChange={(event) => onChange({ method: event.target.value || null })} as="menu" searchable>
          <option value="">{translate('places.usual', { country: calendar.place.country })}</option>
          {calendar.methods.map((item) => (
            <option key={item.slug} value={item.slug}>{`${item.name} (${num(item.fajr_angle)}°)`}</option>
          ))}
        </Select>
      </div>
      {calendar.night && (
        <div className="grid gap-2">
          <p id="fasting-night" className="text-subhead font-semibold">{translate('places.night')}</p>
          <div role="group" aria-labelledby="fasting-night" className="flex flex-wrap gap-2">
            {RULES.map((rule) => (
              <button key={rule} type="button" aria-pressed={calendar.night === rule} onClick={() => onChange({ night: rule })} className="chip press">{translate(`places.nights.${rule}`)}</button>
            ))}
          </div>
          <p className="max-w-[62ch] text-footnote text-muted-foreground">{translate('places.nightLead')}</p>
        </div>
      )}
    </section>
  );
}
