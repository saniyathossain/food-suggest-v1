// The fast that is on or comes next, for one district (GET /fasting). The server sends every sehri and iftar still ahead with its
// own offset, so "what is next" stays right on a page left open and on a device set to another time zone.
import { endpoints, useResource } from '@/lib/api';
import { useMinute } from '@/lib/countdown';
import { digits, useI18n } from '@/lib/i18n';
import type { FastEvent, Fasting, Lang } from '@/lib/types';

const MINUTE = 60_000;
const DAY = 86_400_000;
/** Bangladesh is six hours ahead of UTC, all year */
const DHAKA = 21_600_000;
const dhakaDay = (at: number): number => Math.floor((at + DHAKA) / DAY);

export function useFasting(district: string | null, wanted: boolean) {
  const { lang } = useI18n();
  return useResource<Fasting | null>(wanted ? endpoints.fasting(lang, district ?? '') : null);
}

/** The whole minutes until a moment, and the days until it on the calendar in Bangladesh. */
export const untilMoment = (at: string, now: number): { left: number; days: number } => ({
  left: Math.ceil((Date.parse(at) - now) / MINUTE),
  days: dhakaDay(Date.parse(at)) - dhakaDay(now),
});

/** Today's date in Bangladesh, as the server counts it. */
export const dhakaToday = (): string => new Date(Date.now() + DHAKA).toISOString().slice(0, 10);

/** Minutes since midnight in Bangladesh, whatever the device's own zone. */
export const dhakaMinute = (now: number): number => ((now + DHAKA) % DAY) / MINUTE;

/** The next sehri or iftar, the whole minutes until it and the days on the calendar (null once the last one has passed). */
export function useNextFast(fasting: Fasting | null | undefined): { event: FastEvent; left: number; days: number } | null {
  const now = useMinute();
  const event = fasting?.upcoming.find((item) => Date.parse(item.at) > now);
  return event ? { event, ...untilMoment(event.at, now) } : null;
}

/** "45 days" from two days up (counted on the calendar, as the notes about the first day do), else "2 h 14 min". */
export function useTimeLeft(): (minutes: number, days: number) => string {
  const { t, lang } = useI18n();
  const hoursLeft = useHours();
  return (minutes, days) => (days >= 2 ? t.fastTimes.days.replace('{n}', digits(String(days), lang)) : hoursLeft(minutes));
}

/** "12 h 6 min". */
export function useHours(): (minutes: number) => string {
  const { t, lang } = useI18n();
  return (minutes) => {
    const hours = Math.floor(minutes / 60);
    const rest = minutes % 60;
    const parts = [hours > 0 ? `${hours} ${t.common.h}` : '', rest > 0 || hours === 0 ? `${rest} ${t.common.min}` : ''];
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
