// A person's own readings over time, the ones taken last first: blood pressure as its two numbers, weight, sugar. The app draws them and says
// how much they changed; it does not judge them here.
import { ReadingsShape } from '@/components/kit/shapes';
import { useEffect, useState } from 'react';
import { Trend, type TrendLine } from '@/components/charts/Trend';
import { ArrowRight, Plus } from '@/components/icons/page';
import { buttonClass } from '@/components/ui/button-styles';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Lab, LabKind, Person } from '@/lib/types';
import { Pane } from './Pane';

const SHOWN = 3;
const HISTORY = '/account?tab=history';
/** measures drawn together; every other kind stands alone */
const KINDS: LabKind[][] = [['bp_systolic', 'bp_diastolic'], ['weight_kg'], ['fasting_glucose'], ['hba1c'], ['hemoglobin'], ['tsh'], ['alt']];
const HUES = ['var(--chart-1)', 'var(--chart-4)'];

type Measure = { kinds: LabKind[]; days: string[]; rows: Lab[][] };

function measuresOf(labs: Lab[]): Measure[] {
  return KINDS.map((kinds) => {
    const rows = kinds.map((kind) => labs.filter((lab) => lab.kind === kind).sort((left, right) => left.taken_on.localeCompare(right.taken_on)));
    return { kinds, rows, days: [...new Set(rows.flat().map((lab) => lab.taken_on))].sort() };
  })
    .filter((measure) => measure.rows.every((row) => row.length > 0))
    .sort((left, right) => (right.days.at(-1) ?? '').localeCompare(left.days.at(-1) ?? ''))
    .slice(0, SHOWN);
}

function Reading({ measure }: { measure: Measure }) {
  const { translate, words, num, lang } = useI18n();
  const { kinds, days, rows } = measure;
  const write = (day: string) => new Date(`${day}T12:00:00`).toLocaleDateString(lang === 'bn' ? 'bn-BD' : 'en-GB', { day: 'numeric', month: 'short' });
  const isPressure = kinds.length > 1;
  const name = isPressure ? translate('bp.title') : translate(`labs.kinds.${kinds[0] ?? 'weight_kg'}`);
  const lines: TrendLine[] = rows.map((row, index) => ({
    key: kinds[index] ?? '',
    label: isPressure ? words.dash.pressure[index] ?? '' : name,
    color: HUES[index] ?? '',
    values: days.map((day) => row.filter((lab) => lab.taken_on === day).at(-1)?.value ?? null),
  }));
  const change = rows.map((row) => Math.round(((row.at(-1)?.value ?? 0) - (row[0]?.value ?? 0)) * 10) / 10);
  const signed = change.map((value) => `${value > 0 ? '+' : value < 0 ? '−' : '±'}${num(Math.abs(value))}`).join(' / ');
  return (
    <li className="reading">
      <h3>{name}</h3>
      <p>
        <strong className="numeral">{rows.map((row) => num(row.at(-1)?.value ?? 0)).join('/')}</strong> <span>{rows[0]?.[0]?.unit}</span>
      </p>
      <small>{days.length > 1 ? translate('dash.changed', { n: signed, day: write(days[0] ?? '') }) : write(days[0] ?? '')}</small>
      {days.length > 1 && <Trend isEdged height={64} lines={lines} names={days.map(write)} ticks={[]} format={(value) => num(value)} label={name} />}
      {isPressure && days.length > 1 && <p aria-hidden className="reading-key">{lines.map((line) => <span key={line.key}><i style={{ background: line.color }} />{line.label}</span>)}</p>}
    </li>
  );
}

export function Readings({ profile, className }: { profile: number; className?: string }) {
  const { translate, lang } = useI18n();
  const [labs, setLabs] = useState<Lab[] | undefined>(undefined);
  useEffect(() => {
    let live = true;
    // afresh each time: a reading may just have been added on the account page
    send<Person[]>(`/api/v1/me/profiles?lang=${lang}`, 'GET')
      .then((people) => live && setLabs(people.find((person) => person.id === profile)?.labs ?? []))
      .catch(() => live && setLabs([]));
    return () => {
      live = false;
    };
  }, [profile, lang]);
  const measures = measuresOf(labs ?? []);
  return (
    <Pane id="readings-title" title={translate('dash.readings')} className={className} aside={<a href={HISTORY} onClick={onLink} className="dash-more">{translate('dash.all')} <ArrowRight size={16} /></a>}>
      {labs === undefined && <ReadingsShape />}
      {labs !== undefined && measures.length === 0 && (
        <div className="dash-nothing">
          <p>{translate('dash.noReadings')}</p>
          <a href={HISTORY} onClick={onLink} className={buttonClass('outline')}>{translate('labs.add')} <Plus /></a>
        </div>
      )}
      <ul className="readings">{measures.map((measure) => <Reading key={measure.kinds[0]} measure={measure} />)}</ul>
    </Pane>
  );
}
