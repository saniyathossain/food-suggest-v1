// Today's tip: one habit from the plan for the saved profile (or general guidance without one), picked by the date, on an
// papaya pane.
import { Heading } from '@/components/kit/heading';
import { Icon } from '@/components/icons';
import { Lightbulb } from '@/components/icons/page';
import { TextBone } from '@/components/kit/bones';
import { Bone } from '@/components/kit/ink';
import { useI18n } from '@/lib/i18n';
import { pickForToday, usePlan } from '@/lib/plan';
import { usePrefs } from '@/lib/prefs';
import type { Profile } from '@/lib/types';

const GENERAL: Profile = { country: 'BD', age: 35, gender: 'female', conditions: [] };

export function Tip() {
  const { translate, lang } = useI18n();
  const { profile } = usePrefs();
  const { data, error } = usePlan(profile ?? GENERAL, lang);
  if (error) return null;
  const habit = pickForToday(data?.habits ?? []);
  if (data && !habit) return null;
  return (
    <aside aria-labelledby="tip-title" data-fruit="papaya" className="juice grid content-start gap-4 p-5 sm:p-6">
      <span className="tile size-11 rounded-md [--tone:var(--coral)]">
        {habit ? <Icon name={habit.icon} size={22} /> : <Lightbulb size={22} />}
      </span>
      <div className="grid min-w-0 gap-1.5">
        <Heading icon={Lightbulb} as="h2" id="tip-title" className="text-footnote font-semibold text-muted-foreground">{translate('home.tip')}</Heading>
        {!habit && (
          <>
            <Bone className="h-6 w-2/3" />
            <TextBone />
          </>
        )}
        {habit && <p className="text-title-3 font-semibold">{habit.title}</p>}
        {habit && <p className="max-w-[70ch] text-subhead text-muted-foreground">{habit.detail}</p>}
      </div>
    </aside>
  );
}
