// What the person form holds while it is being filled in (every number as typed text), and the way there and back to the account's own shape.
import type { Activity, Allergen, Budget, Gender, Kinship, Person, PersonInput, Pregnancy } from '@/lib/types';

export interface PersonDraft {
  name: string;
  relation: Kinship;
  birthYear: string;
  gender: Gender;
  pregnancy: Pregnancy;
  mode: string;
  /** condition slug -> the year it was found, or '' */
  conditions: Record<string, string>;
  allergies: string;
  surgeries: string;
  height: string;
  waist: string;
  sleep: string;
  activity: Activity | '';
  budget: Budget | '';
  allergens: Allergen[];
  district: string;
}

const text = (value: number | null | undefined) => (value ? String(value) : '');

export function draftOf(person: Person | null, name: string): PersonDraft {
  return {
    name: person?.name ?? name,
    relation: person?.relation ?? 'me',
    birthYear: text(person?.birth_year),
    gender: person?.gender ?? 'female',
    pregnancy: person?.pregnancy ?? 'none',
    mode: person?.mode ?? 'everyday',
    conditions: Object.fromEntries((person?.conditions ?? []).map((row) => [row.condition.slug, text(row.diagnosed_year)])),
    allergies: (person?.allergies ?? []).join('\n'),
    surgeries: (person?.surgeries ?? []).join('\n'),
    height: text(person?.height_cm),
    waist: text(person?.waist_cm),
    sleep: text(person?.sleep_hours),
    activity: person?.activity ?? '',
    budget: person?.budget ?? '',
    allergens: person?.allergens ?? [],
    district: person?.district ?? '',
  };
}

const ordered = (draft: PersonDraft) => JSON.stringify({ ...draft, allergens: [...draft.allergens].sort(), conditions: Object.entries(draft.conditions).sort(([left], [right]) => left.localeCompare(right)) });

/** The order things were pressed in does not count as a change. */
export const sameDraft = (left: PersonDraft, right: PersonDraft): boolean => ordered(left) === ordered(right);

/** A Bangla keyboard types ১৯৮৮; the account keeps 1988. */
export const latinDigits = (typed: string): string => typed.replace(/[০-৯]/g, (digit) => String(digit.charCodeAt(0) - 0x09e6));

/** `{ field: number }`, or nothing when the box is empty. */
function numbered(field: string, typed: string): Record<string, number> {
  const clean = typed.trim().replace(',', '.');
  return clean ? { [field]: Number(clean) } : {};
}

export function bodyOf(draft: PersonDraft): PersonInput {
  return {
    name: draft.name,
    relation: draft.relation,
    gender: draft.gender,
    pregnancy: draft.gender === 'female' ? draft.pregnancy : 'none',
    mode: draft.mode,
    allergies: draft.allergies.split('\n'),
    surgeries: draft.surgeries.split('\n'),
    conditions: Object.entries(draft.conditions).map(([slug, year]) => ({ slug, ...numbered('diagnosed_year', year) })),
    allergens: draft.allergens,
    ...numbered('birth_year', draft.birthYear),
    ...numbered('height_cm', draft.height),
    ...numbered('waist_cm', draft.waist),
    ...numbered('sleep_hours', draft.sleep),
    ...(draft.activity === '' ? {} : { activity: draft.activity }),
    ...(draft.budget === '' ? {} : { budget: draft.budget }),
    ...(draft.district === '' ? {} : { district: draft.district }),
  };
}
