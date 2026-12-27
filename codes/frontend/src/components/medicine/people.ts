// Whose medicines: the people of the account, and what the one shown takes.
import { endpoints, useResource } from '@/lib/api';
import { feature, useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import type { MyMedicines, Person } from '@/lib/types';

/** Nobody signed in, or a tier without the medicines: nothing is asked. */
export function useMayKeep(): boolean {
  const { me } = useAuth();
  return me !== null && me !== undefined && feature(me, 'medicines') !== 0;
}

export function usePeople(): { people: Person[] | undefined; failed: boolean } {
  const { lang } = useI18n();
  const { data, error } = useResource<Person[]>(useMayKeep() ? endpoints.people(lang) : null);
  return { people: data, failed: error !== undefined };
}

export function useMyMedicines(profile: number | undefined) {
  const { lang } = useI18n();
  return useResource<MyMedicines>(profile !== undefined && useMayKeep() ? endpoints.myMedicines(profile, lang) : null);
}

/** The generic medicines the first person of the account takes now. */
export function useMyGenerics(): string[] {
  const { people } = usePeople();
  const taken = people?.[0]?.medicines.filter((item) => !item.stopped_on).flatMap((item) => (item.generic ? [item.generic.slug] : []));
  return [...new Set(taken)];
}
