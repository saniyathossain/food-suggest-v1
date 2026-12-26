// The nearest place to fast in. The browser asks where the device is only when the button is pressed, and compares it here with the
// bare positions of the places: the person's own position is neither sent nor kept.
import { endpoints, send } from '@/lib/api';

type Dot = [code: string, latitude: number, longitude: number];

export type NearestFailure = 'denied' | 'unknown';

const RADIUS = 6371;
/** farther than this the device's clock is probably set to somewhere else, so every place is looked through */
const NEAR = 120;
const PATIENCE = 15_000;
/** names browsers still give for clocks the list knows under a newer one */
const RENAMED: Record<string, string> = {
  'Asia/Calcutta': 'Asia/Kolkata',
  'Asia/Katmandu': 'Asia/Kathmandu',
  'Asia/Rangoon': 'Asia/Yangon',
  'Asia/Saigon': 'Asia/Ho_Chi_Minh',
  'Europe/Kiev': 'Europe/Kyiv',
  'America/Buenos_Aires': 'America/Argentina/Buenos_Aires',
};

const radians = (degrees: number): number => (degrees * Math.PI) / 180;

/** Kilometres over the ground between two positions. */
export function distance(fromLatitude: number, fromLongitude: number, toLatitude: number, toLongitude: number): number {
  const half = Math.sin(radians(toLatitude - fromLatitude) / 2) ** 2 + Math.cos(radians(fromLatitude)) * Math.cos(radians(toLatitude)) * Math.sin(radians(toLongitude - fromLongitude) / 2) ** 2;
  return 2 * RADIUS * Math.asin(Math.min(1, Math.sqrt(half)));
}

function closest(dots: Dot[], latitude: number, longitude: number): { code: string; away: number } | null {
  let best: { code: string; away: number } | null = null;
  for (const [code, dotLatitude, dotLongitude] of dots) {
    const away = distance(latitude, longitude, dotLatitude, dotLongitude);
    if (!best || away < best.away) best = { code, away };
  }
  return best;
}

/** A page opened without https may not ask for the position. */
export const canLocate = (): boolean => window.isSecureContext && 'geolocation' in navigator;

function position(): Promise<GeolocationPosition> {
  return new Promise((resolve, reject) => navigator.geolocation.getCurrentPosition(resolve, reject, { timeout: PATIENCE, maximumAge: 600_000 }));
}

/** The code of the nearest place; throws a NearestFailure. */
export async function nearestPlace(): Promise<string> {
  const found = await position().catch((failure: GeolocationPositionError) => {
    throw (failure.code === failure.PERMISSION_DENIED ? 'denied' : 'unknown') satisfies NearestFailure;
  });
  const { latitude, longitude } = found.coords;
  const own = Intl.DateTimeFormat().resolvedOptions().timeZone;
  try {
    const here = closest(await send<Dot[]>(endpoints.placeDots(RENAMED[own] ?? own), 'GET'), latitude, longitude);
    if (here && here.away <= NEAR) return here.code;
    const anywhere = closest(await send<Dot[]>(endpoints.placeDots(''), 'GET'), latitude, longitude);
    if (anywhere) return anywhere.code;
  } catch {
    // no answer from the server: the same words as for no position
  }
  throw 'unknown' satisfies NearestFailure;
}
