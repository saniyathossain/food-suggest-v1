// The parts of the person form, laid out like a settings page: what the part is about on the left, its fields on the right (stacked on a
// phone). Every field has its name above it.
import type { ReactNode } from 'react';
import { UpgradeCard } from '@/components/account/Upgrade';
import { FilterChip } from '@/components/kit/filterchip';
import { PlacePick } from '@/components/plan/PlacePick';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Segmented, type SegmentOption } from '@/components/ui/segmented';
import { useI18n } from '@/lib/i18n';
import { latinDigits, type PersonDraft } from '@/lib/persondraft';
import type { Activity, Bootstrap, Budget, Gender, Kinship, Pregnancy } from '@/lib/types';
import { cn } from '@/lib/utils';

const RELATIONS: Kinship[] = ['me', 'spouse', 'child', 'parent', 'sibling', 'other'];
const GENDERS: Gender[] = ['female', 'male', 'other'];
const PREGNANCIES: Pregnancy[] = ['none', 'pregnant', 'breastfeeding'];
const ACTIVITIES: Activity[] = ['sedentary', 'light', 'moderate', 'active'];
const BUDGETS: Budget[] = ['low', 'medium', 'high'];

export interface PartProps {
  draft: PersonDraft;
  set: (change: Partial<PersonDraft>) => void;
  errors: Record<string, string>;
}

function Part({ title, hint, children }: Readonly<{ title: string; hint: string; children: ReactNode }>) {
  return (
    <section className="grid gap-4 border-t py-7 first:border-t-0 first:pt-0 lg:grid-cols-[15rem_minmax(0,1fr)] lg:gap-10">
      <div className="grid content-start gap-1">
        <h3 className="text-headline">{title}</h3>
        <p className="text-footnote text-muted-foreground">{hint}</p>
      </div>
      <div className="grid max-w-3xl content-start gap-5">{children}</div>
    </section>
  );
}

function Choice<Value extends string>({ label, value, options, onChange }: { label: string; value: Value; options: SegmentOption<Value>[]; onChange: (value: Value) => void }) {
  return (
    <div className="grid min-w-0 gap-1.5">
      <span aria-hidden className="text-subhead font-medium">{label}</span>
      <Segmented className="w-fit max-w-full" label={label} value={value} options={options} onChange={onChange} />
    </div>
  );
}

type FieldProps = { id: string; label: string; value: string; onChange: (value: string) => void; error?: string | undefined; hint?: string; placeholder?: string; kind?: 'text' | 'year' | 'number'; className?: string };

function Field({ id, label, value, onChange, error, hint, placeholder, kind = 'text', className }: FieldProps) {
  const typed = (raw: string) => (kind === 'year' ? latinDigits(raw).replace(/\D/g, '') : kind === 'number' ? latinDigits(raw).replace(/[^\d.,]/g, '') : raw);
  const note = error ?? hint;
  return (
    <div className={cn('grid content-start gap-1.5', className)}>
      <Label htmlFor={id}>{label}</Label>
      <Input
        id={id}
        value={value}
        placeholder={placeholder}
        inputMode={kind === 'text' ? undefined : kind === 'year' ? 'numeric' : 'decimal'}
        maxLength={kind === 'text' ? undefined : kind === 'year' ? 4 : 5}
        onChange={(event) => onChange(typed(event.target.value))}
        aria-invalid={Boolean(error) || undefined}
        aria-describedby={note ? `${id}-note` : undefined}
      />
      {note && <p id={`${id}-note`} className={cn('text-footnote', error ? 'text-avoid-ink' : 'text-muted-foreground')}>{note}</p>}
    </div>
  );
}

function Lines({ id, label, hint, placeholder, value, onChange }: { id: string; label: string; hint: string; placeholder: string; value: string; onChange: (value: string) => void }) {
  return (
    <div className="grid gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      <textarea id={id} placeholder={placeholder} rows={2} value={value} onChange={(event) => onChange(event.target.value)} aria-describedby={`${id}-note`} className="field rounded-xl p-3 text-subhead" />
      <p id={`${id}-note`} className="text-footnote text-muted-foreground">{hint}</p>
    </div>
  );
}

export function WhoPart({ draft, set, errors }: PartProps) {
  const { translate } = useI18n();
  return (
    <Part title={translate('account.parts.who.title')} hint={translate('account.parts.who.hint')}>
      <div className="grid gap-4 sm:grid-cols-[minmax(0,1fr)_11rem]">
        <Field id="person-name" label={translate('account.name')} placeholder={translate('ph.name')} value={draft.name} onChange={(name) => set({ name })} error={errors.name} />
        <Field id="person-year" kind="year" label={translate('account.birthYear')} placeholder={translate('ph.birthYear')} value={draft.birthYear} onChange={(birthYear) => set({ birthYear })} error={errors.birth_year} />
      </div>
      <Choice label={translate('account.relationLabel')} value={draft.relation} onChange={(relation) => set({ relation })} options={RELATIONS.map((value) => ({ value, label: translate(`account.relation.${value}`) }))} />
      <Choice label={translate('profile.gender')} value={draft.gender} onChange={(gender) => set({ gender })} options={GENDERS.map((value) => ({ value, label: translate(`gender.${value}`) }))} />
      {draft.gender === 'female' && <Choice label={translate('account.pregnancy')} value={draft.pregnancy} onChange={(pregnancy) => set({ pregnancy })} options={PREGNANCIES.map((value) => ({ value, label: translate(`account.pregnancyOptions.${value}`) }))} />}
    </Part>
  );
}

export function ConditionPart({ draft, set, boot, cap }: PartProps & { boot: Bootstrap; cap: number }) {
  const { translate } = useI18n();
  const chosen = boot.conditions.filter((condition) => condition.slug in draft.conditions);
  const toggle = (slug: string) => {
    const { [slug]: had, ...rest } = draft.conditions;
    set({ conditions: had === undefined ? { ...rest, [slug]: '' } : rest });
  };
  return (
    <Part title={translate('account.conditions')} hint={translate('account.parts.conditions.hint')}>
      <div role="group" aria-label={translate('account.conditions')} className="flex flex-wrap gap-2">
        {boot.conditions.map((condition) => (
          <FilterChip key={condition.slug} on={condition.slug in draft.conditions} onClick={() => toggle(condition.slug)} label={condition.name} />
        ))}
      </div>
      {cap >= 0 && chosen.length > cap && <UpgradeCard text={translate('tiers.limitedConditions', { list: String(chosen.length - cap) })} />}
      {chosen.length > 0 && (
        <div className="grid gap-3 sm:grid-cols-2">
          {chosen.map((condition) => (
            <Field key={condition.slug} id={`year-${condition.slug}`} kind="year" label={translate('account.foundIn', { name: condition.name })} placeholder={translate('account.foundInHint')} value={draft.conditions[condition.slug] ?? ''} onChange={(year) => set({ conditions: { ...draft.conditions, [condition.slug]: year } })} />
          ))}
        </div>
      )}
      <Lines id="surgeries" label={translate('account.surgeries')} hint={translate('account.surgeriesHint')} placeholder={translate('ph.surgeries')} value={draft.surgeries} onChange={(surgeries) => set({ surgeries })} />
    </Part>
  );
}

export function AllergyPart({ draft, set, boot }: PartProps & { boot: Bootstrap }) {
  const { translate } = useI18n();
  return (
    <Part title={translate('account.allergies')} hint={translate('account.parts.allergies.hint')}>
      <div role="group" aria-label={translate('account.allergies')} className="flex flex-wrap gap-2">
        {boot.allergens.map((kind) => {
          const on = draft.allergens.includes(kind);
          return <FilterChip key={kind} on={on} label={translate(`account.allergen.${kind}`)} onClick={() => set({ allergens: on ? draft.allergens.filter((item) => item !== kind) : [...draft.allergens, kind] })} />;
        })}
      </div>
      <Lines id="allergies" label={translate('account.otherAllergies')} hint={translate('account.allergiesHint')} placeholder={translate('ph.allergies')} value={draft.allergies} onChange={(allergies) => set({ allergies })} />
    </Part>
  );
}

export function FoodPart({ draft, set, boot, modesAllowed }: PartProps & { boot: Bootstrap; modesAllowed: boolean }) {
  const { translate } = useI18n();
  return (
    <Part title={translate('account.parts.food.title')} hint={translate('account.parts.food.hint')}>
      {boot.modes.length > 1 && <Choice label={translate('modes.title')} value={draft.mode} onChange={(mode) => set({ mode })} options={boot.modes.map((item) => ({ value: item.slug, label: item.name }))} />}
      {!modesAllowed && boot.modes.some((item) => item.slug === draft.mode && item.needs_tier) && <UpgradeCard text={translate('tiers.limitedMode')} />}
      <Choice label={translate('account.budgetLabel')} value={draft.budget} onChange={(budget) => set({ budget })} options={[{ value: '' as Budget | '', label: translate('account.notSet') }, ...BUDGETS.map((value) => ({ value, label: translate(`account.budget.${value}`) }))]} />
      <div className="grid max-w-sm gap-1.5">
        <Label htmlFor="person-place">{translate('places.label')}</Label>
        <PlacePick id="person-place" value={draft.place} onChange={(place) => set({ place })} />
        <p className="text-footnote text-muted-foreground">{translate('places.hint')}</p>
      </div>
    </Part>
  );
}

export function BodyPart({ draft, set, errors }: PartProps) {
  const { translate } = useI18n();
  return (
    <Part title={translate('account.parts.body.title')} hint={translate('account.aboutYouHint')}>
      <div className="grid gap-4 sm:grid-cols-3">
        <Field id="person-height" kind="number" label={translate('account.heightCm')} value={draft.height} onChange={(height) => set({ height })} error={errors.height_cm} />
        <Field id="person-waist" kind="number" label={translate('account.waistCm')} value={draft.waist} onChange={(waist) => set({ waist })} error={errors.waist_cm} />
        <Field id="person-sleep" kind="number" label={translate('account.sleepHours')} value={draft.sleep} onChange={(sleep) => set({ sleep })} error={errors.sleep_hours} />
      </div>
      <Choice label={translate('account.activityLabel')} value={draft.activity} onChange={(activity) => set({ activity })} options={[{ value: '' as Activity | '', label: translate('account.notSet') }, ...ACTIVITIES.map((value) => ({ value, label: translate(`account.activity.${value}`) }))]} />
    </Part>
  );
}
