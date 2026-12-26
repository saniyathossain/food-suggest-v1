// The fast that is on or comes next, in one place (GET /fasting). The server sends every sehri and iftar still ahead with its
// own offset, so "what is next" stays right on a page left open and on a device set to another time zone.
import { endpoints, useResource } from '@/lib/api';
import { useMinute } from '@/lib/countdown';
import { digits, useI18n } from '@/lib/i18n';
import type { FastEvent, Fasting, Lang, NightRule, PersonalPlan } from '@/lib/types';

const MINUTE = 60_000;
const DAY = 86_400_000;
/** the clock of whoever has chosen no place */
const HOME = 'Asia/Dhaka';

export type PlaceRules = Readonly<{ place: string; method: string | null; night: NightRule | null }>;
const NOWHERE: PlaceRules = { place: '', method: null, night: null };

export function useFasting(ask: PlaceRules, wanted: boolean) {
  const { lang } = useI18n();
  return useResource<Fasting | null>(wanted ? endpoints.fasting(lang, ask) : null);
}

/** The fast a person's plan follows, for their own place; nothing is asked for while the plan follows none. */
export function usePlanFasting(plan: PersonalPlan | undefined) {
  const ask = plan ? { place: plan.place ?? '', method: plan.time_method, night: plan.night } : NOWHERE;
  return useFasting(ask, plan?.plan.mode?.kind === 'religious_fast');
}

/** Minutes a moment such as "2027-02-09T05:18:00-05:00" is ahead of UTC. */
function offsetOf(at: string): number {
  const [, sign = '+', hours = '0', minutes = '0'] = /([+-])(\d\d):(\d\d)$/.exec(at) ?? [];
  return (sign === '-' ? -1 : 1) * (Number(hours) * 60 + Number(minutes));
}

/** The whole minutes until a moment, and the days until it on the calendar of its own place. */
export function untilMoment(at: string, now: number): { left: number; days: number } {
  const moment = Date.parse(at);
  const day = (time: number) => Math.floor((time + offsetOf(at) * MINUTE) / DAY);
  return { left: Math.ceil((moment - now) / MINUTE), days: day(moment) - day(now) };
}

/** Today's date on the clock of a place, whatever the device's own zone. */
export function todayIn(zone: string = HOME, now: number = Date.now()): string {
  try {
    return new Intl.DateTimeFormat('en-CA', { timeZone: zone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(now);
  } catch {
    // a clock this browser has not heard of: its own is nearer than none
    return new Intl.DateTimeFormat('en-CA', { year: 'numeric', month: '2-digit', day: '2-digit' }).format(now);
  }
}

/** Days on the calendar from one ISO date to another. */
export const daysBetween = (from: string, to: string): number => Math.round((Date.parse(to) - Date.parse(from)) / DAY);

/** The next sehri or iftar, the whole minutes until it and the days on the calendar (null once the last one has passed). */
export function useNextFast(fasting: Fasting | null | undefined): { event: FastEvent; left: number; days: number } | null {
  const now = useMinute();
  const event = fasting?.upcoming.find((item) => Date.parse(item.at) > now);
  return event ? { event, ...untilMoment(event.at, now) } : null;
}

/** "45 days" from two days up (counted on the calendar, as the notes about the first day do), else "2 h 14 min". */
export function useTimeLeft(): (minutes: number, days: number) => string {
  const { translate, lang } = useI18n();
  const hoursLeft = useHours();
  return (minutes, days) => (days >= 2 ? translate('fastTimes.days', { n: digits(String(days), lang) }) : hoursLeft(minutes));
}

/** "12 h 6 min". */
export function useHours(): (minutes: number) => string {
  const { translate, lang } = useI18n();
  return (minutes) => {
    const hours = Math.floor(minutes / 60);
    const rest = minutes % 60;
    const parts = [hours > 0 ? `${hours} ${translate('common.h')}` : '', rest > 0 || hours === 0 ? `${rest} ${translate('common.min')}` : ''];
    return digits(parts.filter(Boolean).join(' '), lang);
  };
}

/** An ISO date in words: "Tue, 9 February". */
export function dayWords(day: string, lang: Lang, weekday: 'short' | 'long' = 'short'): string {
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  return digits(new Date(`${day}T00:00:00`).toLocaleDateString(locale, { weekday, day: 'numeric', month: 'long' }), lang);
}

/** "17:52" as "5:52": a table's heading already says which part of the day it is. */
export function shortTime(time: string | null, lang: Lang): string {
  if (time === null) return '–';
  const [hour = '0', minute = '00'] = time.split(':');
  return digits(`${Number(hour) % 12 || 12}:${minute}`, lang);
}
