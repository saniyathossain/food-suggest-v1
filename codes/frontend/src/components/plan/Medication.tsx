// The plan's medicine checks: what needs care together and with food (marking the foods of this plan), and how each medicine is taken.
import { Info } from '@/components/icons/page';
import { TriangleAlert } from '@/components/icons';
import { Heading } from '@/components/kit/heading';
import { Cite, Findings } from '@/components/medicine/Findings';
import { PlateSign } from '@/components/medicine/PlateSign';
import { useI18n } from '@/lib/i18n';
import type { MedicationReport } from '@/lib/types';

export function Medication({ report }: { report: MedicationReport }) {
  const { translate } = useI18n();
  const nothing = report.drugs.length === 0 && report.foods.length === 0;
  return (
    <div className="grid gap-6">
      <p className="flex max-w-[70ch] items-start gap-2 text-subhead">
        <TriangleAlert size={18} className="mt-0.5 shrink-0 text-limit" /> {translate('meds.checksLead')}
      </p>
      {nothing && <p className="text-subhead text-muted-foreground">{translate('meds.none')}</p>}
      <Findings drugs={report.drugs} foods={report.foods} />
      {report.timing.length > 0 && (
        <section className="grid gap-3">
          <Heading icon={Info}>{translate('meds.label')}</Heading>
          <ul className="med-notes sm:grid-cols-2">
            {report.timing.map((row) => (
              <li key={row.medicine}>
                <p className="med-note-head"><strong>{row.medicine}</strong><span className="med-plate"><PlateSign timing={row.food_timing} /> {translate(`meds.foodOptions.${row.food_timing}`)}</span></p>
                {row.how_to_take && <p>{row.how_to_take}</p>}
                <Cite source={row.source} />
              </li>
            ))}
          </ul>
        </section>
      )}
    </div>
  );
}
