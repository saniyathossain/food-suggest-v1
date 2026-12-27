// One ingredient of the dish: its picture and name, in which form it was weighed, its weight (also by the spoon, the cup or the piece where somebody weighed one), the calories it brings.
import { FoodThumb } from '@/components/FoodRow';
import { X } from '@/components/icons/page';
import { Counter } from '@/components/kit/counter';
import { Rolling } from '@/components/kit/rolling';
import { IconButton } from '@/components/ui/icon-button';
import { Select } from '@/components/ui/select';
import { MOST_GRAMS, stepFor, type Part } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import type { DishPart, FoodSearch } from '@/lib/types';
import { cn } from '@/lib/utils';

type Props = Readonly<{
  part: Part;
  /** what the catalogue in this browser knows of it */
  food: FoodSearch | undefined;
  /** what the server counted; undefined until its first answer */
  counted: DishPart | undefined;
  color: string;
  onChange: (next: Part) => void;
  onRemove: () => void;
}>;

export function PartRow({ part, food, counted, color, onChange, onRemove }: Props) {
  const { translate, num } = useI18n();
  const name = food?.name ?? counted?.name ?? part.food;
  const forms = counted?.forms ?? [];
  return (
    <li className="maker-part">
      <FoodThumb image={food?.image ?? counted?.image ?? null} cutout={food?.cutout} name={name} category={food?.category ?? counted?.category ?? ''} size="size-12" />
      <div className="min-w-0">
        <p className="text-callout font-semibold">{name}</p>
        {forms.length === 1 && <p className="text-footnote text-muted-foreground">{forms[0]?.name}</p>}
        {forms.length > 1 && (
          <Select as="menu" value={counted?.form ?? ''} onChange={(event) => onChange({ ...part, form: event.target.value })} aria-label={translate('maker.form')} className="maker-form">
            {forms.map((form) => <option key={form.slug} value={form.slug}>{form.name}</option>)}
          </Select>
        )}
      </div>
      <IconButton icon={X} label={translate('maker.remove', { food: name })} onClick={onRemove} className="text-muted-foreground" />
      <div className="maker-weight">
        <Counter value={part.grams} min={1} max={MOST_GRAMS} step={stepFor(part.grams)} unit={translate('maker.gram')} label={translate('maker.grams', { food: name })} onChange={(grams) => onChange({ ...part, grams })} />
        {counted?.measures.map(({ measure, grams }) => (
          <button key={measure} type="button" aria-pressed={part.grams === grams} onClick={() => onChange({ ...part, grams })} className={cn('chip press', part.grams === grams && 'chip-on')}>
            {translate(`maker.measures.${measure}`, { n: 1 })}
          </button>
        ))}
        <p className="maker-kcal">
          <i aria-hidden className="dot" style={{ background: color }} />
          {counted?.kcal == null ? (
            <span className="text-footnote text-muted-foreground">{counted ? translate('maker.noFigure') : '…'}</span>
          ) : (
            <><Rolling text={num(Math.round(counted.kcal))} className="text-headline" /> <small>{translate('food.kcal')}</small></>
          )}
        </p>
      </div>
    </li>
  );
}
