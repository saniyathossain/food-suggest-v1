// What is recorded about some medicines: those that need care together, and what to watch in food and drink with each. Used by the plan, the
// medicine pages and "check together". Every line names its source; what is important stands first and says so in words.
import { Foods } from '@/components/icons';
import { CircleAlert, ExternalLink, Pill } from '@/components/icons/page';
import { Heading } from '@/components/kit/heading';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { DrugConflict, FoodConflict, Source } from '@/lib/types';
import { cn } from '@/lib/utils';
import type { Severity } from '@/generated/Severity';

export function Cite({ source }: Readonly<{ source: Source | null }>) {
  if (!source) return null;
  const words = `${source.publisher}: ${source.title}`;
  if (!source.url) return <span className="text-caption text-muted-foreground">{words}</span>;
  return (
    <a href={source.url} target="_blank" rel="noopener noreferrer" className="inline-flex w-fit items-center gap-1 text-caption text-muted-foreground transition-colors hover:text-foreground">
      {words} <ExternalLink size={12} className="shrink-0" />
    </a>
  );
}

function Mark({ severity }: Readonly<{ severity: Severity }>) {
  const { translate } = useI18n();
  return <span className="med-mark" data-severity={severity}><CircleAlert size={14} /> {translate(`meds.severity.${severity}`)}</span>;
}

/** The important ones first; the order inside stays the server's. */
const byWeight = <Row extends { severity: Severity }>(rows: readonly Row[]): Row[] => [...rows].sort((one, other) => Number(other.severity === 'serious') - Number(one.severity === 'serious'));

export function DrugNotes({ rows }: Readonly<{ rows: readonly DrugConflict[] }>) {
  return (
    <ul className="med-notes">
      {byWeight(rows).map((row) => (
        <li key={`${row.first_slug}-${row.second_slug}`}>
          <p className="med-note-head">
            <strong><a href={`/medicines/${row.first_slug}`} onClick={onLink}>{row.first}</a> + <a href={`/medicines/${row.second_slug}`} onClick={onLink}>{row.second}</a></strong>
            <Mark severity={row.severity} />
          </p>
          <p>{row.reason}</p>
          <Cite source={row.source} />
        </li>
      ))}
    </ul>
  );
}

/** `named`: with the medicine's name in front, where there are several. */
export function FoodNotes({ rows, named = true }: Readonly<{ rows: readonly FoodConflict[]; named?: boolean }>) {
  const { translate } = useI18n();
  return (
    <ul className="med-notes">
      {byWeight(rows).map((row) => (
        <li key={`${row.medicine}-${row.item}-${row.advice}`}>
          <p className="med-note-head">
            <strong>{named ? `${row.medicine} + ${row.item}` : row.item}</strong>
            <Mark severity={row.severity} />
          </p>
          <p>{row.advice}</p>
          {row.foods.length > 0 && (
            <p className="flex flex-wrap gap-1.5">
              {row.foods.map(([slug, name]) => {
                const isPlanned = row.in_plan.includes(name);
                return <a key={slug} href={`/food/${slug}`} onClick={onLink} className={cn('med-food press', isPlanned && 'is-planned')}>{name}{isPlanned && ` · ${translate('meds.inPlan')}`}</a>;
              })}
            </p>
          )}
          <Cite source={row.source} />
        </li>
      ))}
    </ul>
  );
}

type Props = Readonly<{ drugs: readonly DrugConflict[]; foods: readonly FoodConflict[] }>;

/** One list under the other, each only when it has something; where there is room a list of several goes in two columns. */
export function Findings({ drugs, foods }: Props) {
  const { translate } = useI18n();
  if (drugs.length === 0 && foods.length === 0) return null;
  return (
    <div className="med-findings grid gap-6">
      {drugs.length > 0 && <section className="grid gap-3"><Heading icon={Pill}>{translate('meds.together')}</Heading><DrugNotes rows={drugs} /></section>}
      {foods.length > 0 && <section className="grid gap-3"><Heading icon={Foods}>{translate('meds.withFood')}</Heading><FoodNotes rows={foods} /></section>}
    </div>
  );
}
