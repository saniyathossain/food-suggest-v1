// A saved person as the API takes them back: every field goes along, so changing one thing never drops another.
import type { Person, PersonInput } from '@/lib/types';

/** `{ [key]: value }`, or nothing for a value that is not there. */
const given = <Key extends string, Value>(key: Key, value: Value | null) => (value === null ? {} : ({ [key]: value } as Record<Key, Value>));

export function personInput(person: Person): PersonInput {
  return {
    name: person.name,
    relation: person.relation,
    gender: person.gender,
    country: person.country,
    pregnancy: person.pregnancy,
    mode: person.mode,
    allergies: person.allergies,
    surgeries: person.surgeries,
    allergens: person.allergens,
    conditions: person.conditions.map((row) => ({ slug: row.condition.slug, ...given('diagnosed_year', row.diagnosed_year) })),
    ...given('birth_year', person.birth_year),
    ...given('height_cm', person.height_cm),
    ...given('waist_cm', person.waist_cm),
    ...given('activity', person.activity),
    ...given('sleep_hours', person.sleep_hours),
    ...given('budget', person.budget),
    ...given('district', person.district),
  };
}
