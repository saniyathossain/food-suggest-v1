// More things the search (⌘K) can find: habits and medicine generics (from one small public index, fetched when the search opens and
// filtered here, so it stays fast and works offline once loaded), and, for staff only, the admin pages.
import { useEffect, useState } from 'react';
import { Icon, KeyRound } from '@/components/icons';
import { Pill } from '@/components/icons/page';
import type { Hit } from '@/components/spotlightHits';
import { endpoints, getJson } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { loadAdminWords, useI18n, type Translate } from '@/lib/i18n';
import { navigate } from '@/lib/router';
import type { Habit, Role } from '@/lib/types';

interface SearchIndex {
  /** how far this tier reaches: 1 pages, foods, conditions and recipes, 2 adds habits and articles, 3 adds medicines (the server decides) */
  level: number;
  habits: Habit[];
  medicines: { slug: string; name: string; group: string }[];
}

const STAFF: Role[] = ['super_admin', 'admin', 'editor', 'medical_reviewer'];
const ADMIN_PAGES = ['conditions', 'coverage', 'rulesio', 'foods', 'accounts', 'tiers', 'payments', 'gateways', 'medicines', 'modes', 'recipes', 'posts', 'calendar', 'media', 'insights', 'audit'] as const;

function useSearchIndex(open: boolean): SearchIndex {
  const { lang } = useI18n();
  const { me } = useAuth();
  const [index, setIndex] = useState<SearchIndex>({ level: Math.max(1, me?.tier.features.find((item) => item.feature === 'spotlight')?.value ?? 1), habits: [], medicines: [] });
  useEffect(() => {
    if (!open) return undefined;
    let live = true;
    void getJson<SearchIndex>(endpoints.searchIndex(lang))
      .then((data) => live && setIndex(data))
      .catch(() => undefined);
    return () => {
      live = false;
    };
  }, [open, lang]);
  return index;
}

const adminLabels = (translate: Translate): Record<(typeof ADMIN_PAGES)[number], string> => ({
  conditions: translate('nav.conditions'),
  coverage: translate('admin.ops.sections.coverage'),
  rulesio: translate('admin.ops.sections.rulesio'),
  foods: translate('admin.newFood'),
  accounts: translate('admin.users'),
  tiers: translate('admin.tiersTitle'),
  payments: translate('admin.paymentsTitle'),
  gateways: translate('admin.gatewaysTitle'),
  medicines: translate('admin.medicinesTitle'),
  modes: translate('admin.modes'),
  recipes: translate('recipes.title'),
  posts: translate('blog.title'),
  calendar: translate('admin.ops.sections.calendar'),
  media: translate('admin.ops.sections.media'),
  insights: translate('admin.ops.sections.insights'),
  audit: translate('admin.ops.sections.audit'),
});

/** Whether the reader may open admin pages. */
export function useIsStaff(): boolean {
  const { me } = useAuth();
  return me !== null && me !== undefined && STAFF.includes(me.role);
}

/** Habit, medicine and admin-page hits for a typed term (none for an empty term), and how far this tier's search reaches. */
export function useMoreHits(open: boolean, term: string, normal: (text: string) => string): { hits: Hit[]; level: number } {
  const { translate, lang } = useI18n();
  const index = useSearchIndex(open);
  const isStaff = useIsStaff();
  const [hasWords, setHasWords] = useState(false);
  useEffect(() => {
    if (open && isStaff) void loadAdminWords(lang).then(() => setHasWords(true)).catch(() => undefined);
  }, [open, isStaff, lang]);
  const level = index.level < 0 ? 3 : index.level;
  if (!term) return { hits: [], level };
  const has = (...parts: (string | undefined)[]) => normal(parts.join(' ')).includes(term);
  const go = (path: string) => () => navigate(path);
  const habits: Hit[] = index.habits
    .filter((habit) => has(habit.title, habit.detail, habit.condition?.name))
    .slice(0, 4)
    .map((habit, position) => ({ id: `h-${position}-${habit.title}`, group: translate('spotlight.habits'), label: habit.title, hint: habit.condition?.name ?? habit.detail, icon: <Icon name={habit.icon} size={18} />, run: go(habit.condition ? `/condition/${habit.condition.slug}` : '/plan') }));
  const medicines: Hit[] = index.medicines
    .filter((item) => has(item.name, item.group))
    .slice(0, 4)
    .map((item) => ({ id: `m-${item.slug}`, group: translate('spotlight.medicines'), label: item.name, hint: item.group, icon: <Pill size={18} />, run: go(`/medicines/${item.slug}`) }));
  const labels = hasWords ? adminLabels(translate) : undefined;
  const admin: Hit[] = labels
    ? ADMIN_PAGES.filter((page) => has(labels[page], page)).slice(0, 4).map((page) => ({ id: `ad-${page}`, group: translate('spotlight.admin'), label: labels[page], icon: <KeyRound size={18} />, run: go(`/admin/${page}`) }))
    : [];
  return { hits: [...habits, ...medicines, ...admin], level };
}
