// What one serving of a recipe of ours comes to. The weights behind it are estimated from the amounts, so every figure says "about", and what
// was left out is named.
import { MACROS, Serving } from '@/components/maker/Serving';
import { useI18n } from '@/lib/i18n';
import type { RecipeFigures } from '@/lib/types';

export function RecipeSum({ figures }: Readonly<{ figures: RecipeFigures }>) {
  const { translate } = useI18n();
  const portions = MACROS.map(({ key, perGram, color }) => ({ value: (figures.each[key] ?? 0) * perGram, color }));
  return (
    <Serving label={translate('maker.each')} each={figures.each} portions={portions} isAbout>
      {figures.uncounted.length > 0 && <p className="maker-whole">{translate('eat.uncounted', { names: figures.uncounted.join(', ') })}</p>}
    </Serving>
  );
}
