// A medicine of the library: its sign, name and group, how it stands to food, and how many notes there are about it.
import { Pill } from '@/components/icons/page';
import { Thumb } from '@/components/kit/thumb';
import { PlateSign } from '@/components/medicine/PlateSign';
import { endpoints, prefetch } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { MedicineCard } from '@/lib/types';
import { cn, tone } from '@/lib/utils';

const TONES = ['var(--tone-sky)', 'var(--river)', 'var(--aubergine)', 'var(--coral)', 'var(--saffron)', 'var(--tone-rose)', 'var(--tone-iris)'];

/** Medicines of one group share a colour. */
export const toneOf = (group: string): string => TONES[[...group].reduce((sum, letter) => sum + letter.charCodeAt(0), 0) % TONES.length] ?? 'var(--primary)';

export function MedicineSign({ group, image = null, large = false }: Readonly<{ group: string; image?: string | null; large?: boolean }>) {
  const size = large ? 'size-20' : 'size-11';
  const tile = <span className={cn('tile shrink-0 rounded-2xl', size)} style={tone(toneOf(group))}><Pill size={large ? 36 : 20} /></span>;
  return image ? <Thumb src={`${image}?w=${large ? 192 : 96}`} lazy={!large} className={cn('shrink-0 rounded-2xl object-cover', size)} fallback={tile} /> : tile;
}

export function MedicineCardView({ item }: { item: MedicineCard }) {
  const { translate, lang } = useI18n();
  const warm = () => prefetch(endpoints.medicine(item.slug, lang));
  const notes = [item.food_notes > 0 && translate('library.foodNotes', { n: item.food_notes }), item.drug_conflicts > 0 && translate('library.drugConflicts', { n: item.drug_conflicts })].filter(Boolean);
  return (
    <a href={`/medicines/${item.slug}`} onClick={onLink} onPointerEnter={warm} onFocus={warm} className="surface med-card">
      <span className="flex min-w-0 items-center gap-3">
        <MedicineSign group={item.group_slug} image={item.image} />
        <span className="grid min-w-0">
          <strong className="truncate text-headline">{item.name}</strong>
          <span className="truncate text-footnote text-muted-foreground">{item.group}</span>
        </span>
      </span>
      <span className="med-plate"><PlateSign timing={item.food_timing} /> {translate(`meds.foodOptions.${item.food_timing}`)}</span>
      <span className="line-clamp-2 text-subhead text-muted-foreground">{item.how_to_take || translate('library.noLabel')}</span>
      {notes.length > 0 && <span className="text-footnote font-medium">{notes.join(' · ')}</span>}
    </a>
  );
}
