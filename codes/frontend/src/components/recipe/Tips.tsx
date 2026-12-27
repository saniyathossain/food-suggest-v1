// The cook's small advice, on a mint card.
import { Check, Leaf } from '@/components/icons/page';
import { useI18n } from '@/lib/i18n';

export function Tips({ tips }: Readonly<{ tips: string[] }>) {
  const { translate } = useI18n();
  if (tips.length === 0) return null;
  return (
    <section aria-labelledby="tips-title" className="pastel grid gap-3 p-6 [--tile:var(--tint-mint)] sm:p-7">
      <h2 id="tips-title" className="flex items-center gap-2 text-title-3">
        <Leaf size={20} /> {translate('recipes.tips')}
      </h2>
      <ul className="grid gap-2.5 sm:grid-cols-2">
        {tips.map((tip) => (
          <li key={tip} className="flex gap-2.5 text-subhead">
            <Check size={17} className="mt-0.5 shrink-0" /> {tip}
          </li>
        ))}
      </ul>
    </section>
  );
}
