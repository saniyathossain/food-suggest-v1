// What a visitor chose on the fasting page (place, how the times are worked out, school of law, the fasts they keep) goes along to the first person
// of their new account. It only fills what is still empty there.
import { send } from '@/lib/api';
import { readPrefs } from '@/lib/prefs';
import type { FastingChoice } from '@/lib/types';

export async function carryFasting(person: number): Promise<void> {
  const { fasting: guest, profile, lang } = readPrefs();
  const place = guest.place ?? profile?.place ?? null;
  const method = guest.method ?? profile?.time_method ?? null;
  const night = guest.night ?? profile?.night ?? null;
  if (!place && !method && !night && !guest.madhab && guest.fasts.length === 0) return;
  const address = `/api/v1/me/profiles/${person}/fasting`;
  try {
    const own = await send<FastingChoice>(`${address}?lang=${lang}`, 'GET');
    await send(address, 'PUT', {
      place: own.place ?? place,
      method: own.method ?? method,
      night: own.night ?? night,
      madhab: own.madhab ?? guest.madhab,
      fasts: own.fasts.length > 0 ? own.fasts : guest.fasts,
    });
  } catch {
    // the account is there all the same; the fasting page asks for what is missing
  }
}
