// The name of the page in the browser's tab. Pages with one subject (a food, a recipe) name themselves through their breadcrumb
// (components/journey/Crumbs); every other address is named here. The server writes the same names into the first answer.
import { useEffect } from 'react';
import type { Dictionary } from '@/lang/en';
import { useI18n } from '@/lib/i18n';

const BRAND = 'Pathya';

function nameOf(path: string, t: Dictionary): string | undefined {
  const names: Record<string, string> = {
    '/': '',
    '/plan': t.nav.plan,
    '/planner': t.nav.meals,
    '/fasting': t.nav.fasting,
    '/foods': t.nav.foods,
    '/recipes': t.nav.recipes,
    '/read': t.nav.read,
    '/medicines': t.nav.medicines,
    '/tools/bmi': t.nav.bmi,
    '/pricing': t.tiers.title,
    '/login': t.auth.signIn,
    '/register': t.auth.signUp,
    '/forgot': t.auth.forgotTitle,
    '/reset': t.auth.resetTitle,
    '/account': t.auth.account,
    '/welcome': t.auth.account,
  };
  return path.startsWith('/admin') ? t.nav.admin : names[path];
}

/** Names the tab after `name`; undefined leaves it as it is, '' is the front page. */
export function useTitle(name: string | undefined): void {
  const { t } = useI18n();
  useEffect(() => {
    if (name !== undefined) document.title = name === '' ? t.missing.front : `${name} · ${BRAND}`;
  }, [name, t]);
}

export function useRouteTitle(path: string): void {
  const { t } = useI18n();
  useTitle(nameOf(path, t));
}
