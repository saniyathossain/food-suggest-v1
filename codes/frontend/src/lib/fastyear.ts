// Fasting all year: what a person chose (place, method, school of law, the sunnah fasts they keep) and the calendar the server makes of it.
// A guest's choice stays on this device; a signed-in person's is saved with the profile.
import { useCallback, useEffect, useState } from 'react';
import { toast } from '@/components/kit/toast';
import { clearCache, endpoints, send, useResource } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { useMinute } from '@/lib/countdown';
import { untilMoment } from '@/lib/fasting';
import { digits, useI18n } from '@/lib/i18n';
import { NO_FASTING, setPrefs, usePrefs } from '@/lib/prefs';
import type { CalendarDay, FastCalendar, FastingChoice, FastingChoiceInput, FastKind, LunarDate, Person, Place, TimeMethod } from '@/lib/types';

export type Mark = 'must' | 'kept' | 'open' | 'closed';

/** How a day stands for this person: Ramadan, a fast they keep, a sunnah fast they do not, a day without fasting, or nothing. */
export function markOf(day: CalendarDay, kinds: Map<string, FastKind>, kept: string[]): Mark | null {
  const found = day.fasts.map((slug) => kinds.get(slug)).filter((kind): kind is FastKind => kind !== undefined);
  if (found.length === 0) return null;
  if (found.some((kind) => kind.stance === 'forbidden')) return 'closed';
  if (found.some((kind) => kind.stance === 'obligatory')) return 'must';
  // "any six days" has no day of its own
  return found.some((kind) => kind.pick === null && kept.includes(kind.slug)) ? 'kept' : 'open';
}

export function useLunarWords(): (lunar: LunarDate) => string {
  const { translate, words, lang } = useI18n();
  return (lunar) => digits(translate('fastYear.lunar', { day: String(lunar.day), month: words.fastYear.months[lunar.month - 1] ?? '', year: String(lunar.year) }), lang);
}

/** How times outside the official table were worked out, in words. */
export function useWorkedOut(): (method: TimeMethod, place: Place) => string {
  const { translate, num } = useI18n();
  return (method, place) =>
    (place.has_table ? translate('fastYear.calculated') : translate('places.calculated'))
      .replace('{name}', method.name)
      .replace('{country}', place.country)
      .replace('{angle}', num(method.fajr_angle))
      .replace('{sehri}', num(method.sehri_care))
      .replace('{iftar}', num(method.iftar_care));
}

/** The sehri or iftar of this day that is still ahead. */
export function useAhead(day: CalendarDay | null): { kind: 'sehri' | 'iftar'; left: number; days: number } | null {
  const now = useMinute();
  if (!day?.times) return null;
  const moments = [
    { kind: 'sehri' as const, at: day.times.sehri_at },
    { kind: 'iftar' as const, at: day.times.iftar_at },
  ];
  const next = moments.find((moment) => Date.parse(moment.at) > now);
  return next ? { kind: next.kind, ...untilMoment(next.at, now) } : null;
}

/** The choice of the person on screen; `choice` is null until it is known. */
export function useFastingChoice() {
  const { translate, lang } = useI18n();
  const auth = useAuth();
  const guest = usePrefs().fasting;
  const people = useResource<Person[]>(auth.status === 'in' ? `/api/v1/me/profiles?lang=${lang}` : null);
  const [chosen, setChosen] = useState<number | null>(null);
  const person = people.data?.find((row) => row.id === chosen) ?? people.data?.[0];
  const personId = person?.id ?? null;
  const [saved, setSaved] = useState<{ id: number; choice: FastingChoice } | null>(null);
  useEffect(() => {
    if (personId === null) return;
    let live = true;
    send<FastingChoice>(`/api/v1/me/profiles/${personId}/fasting?lang=${lang}`, 'GET')
      .then((choice) => live && setSaved({ id: personId, choice }))
      .catch(() => live && setSaved({ id: personId, choice: { ...NO_FASTING, doctor_first: [] } }));
    return () => {
      live = false;
    };
  }, [personId, lang]);
  const own = saved !== null && saved.id === personId ? saved.choice : null;
  const isGuest = auth.status === 'out' || (auth.status === 'in' && (people.error !== undefined || people.data?.length === 0));
  const choice: FastingChoiceInput | null = isGuest ? guest : own;
  const change = useCallback(
    async (patch: Partial<FastingChoiceInput>) => {
      if (isGuest) return setPrefs({ fasting: { ...guest, ...patch } });
      if (own === null || personId === null) return;
      const next = { ...own, ...patch };
      setSaved({ id: personId, choice: next });
      try {
        await send(`/api/v1/me/profiles/${personId}/fasting`, 'PUT', { place: next.place, method: next.method, night: next.night, madhab: next.madhab, fasts: next.fasts });
        // the plan shows this place's times too
        clearCache();
      } catch {
        setSaved({ id: personId, choice: own });
        toast(translate('fastYear.saveFailed'));
      }
    },
    [guest, isGuest, own, personId, translate],
  );
  return { choice, change, doctorFirst: own?.doctor_first ?? [], people: people.data ?? [], person, setPerson: setChosen };
}

export function useFastCalendar(choice: FastingChoiceInput | null, from: string) {
  const { lang } = useI18n();
  const answer = useResource<FastCalendar>(choice ? endpoints.fastCalendar(lang, { ...choice, fasts: [...choice.fasts].sort(), from }) : null);
  // while another month or choice loads the last one stays; words of another language never do
  const [words, setWords] = useState(lang);
  useEffect(() => {
    if (answer.data) setWords(lang);
  }, [answer.data, lang]);
  return { data: answer.data ?? (words === lang ? answer.previous : undefined), error: answer.error, isStale: answer.loading };
}
