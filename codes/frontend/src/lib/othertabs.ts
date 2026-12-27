// Two tabs of the app on one device show the same language, colours, glasses of water and guest's choices (lib/prefs). A person's own data has
// its rule in lib/api, signing in and out in lib/auth.
import { prepareLanguage } from '@/lib/api';
import { loadLanguage } from '@/lib/i18n';
import { followPrefs } from '@/lib/prefs';

export const followOtherTabs = (): void => followPrefs((from, to) => Promise.all([loadLanguage(to), prepareLanguage(from, to)]).catch(() => undefined));
