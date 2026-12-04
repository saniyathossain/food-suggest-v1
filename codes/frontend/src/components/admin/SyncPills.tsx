// A row of filter pills (the reference's second rail): a radio group, quiet when off and the white pill when chosen. Each pill may carry
// the number of rows it would show; a pill with none is dimmed but stays, so the row does not jump.
import { useI18n } from '@/lib/i18n';

export type Pill = { value: string; label: string; count?: number | undefined };
type Props = { pills: Pill[]; value: string; onChange: (value: string) => void; label: string };

export function SyncPills({ pills, value, onChange, label }: Props) {
  const { num } = useI18n();
  return (
    <div role="radiogroup" aria-label={label} className="rail gap-2 pb-1 sm:flex-wrap">
      {pills.map((pill) => (
        <button key={pill.value} type="button" role="radio" aria-checked={pill.value === value} disabled={pill.count === 0 && pill.value !== value} onClick={() => onChange(pill.value)} className="sw-pill press disabled:cursor-not-allowed disabled:opacity-45">
          {pill.label}
          {pill.count !== undefined && <span className="sw-pill-n">{num(pill.count)}</span>}
        </button>
      ))}
    </div>
  );
}
