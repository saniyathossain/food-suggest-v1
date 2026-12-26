// The name of the page in the browser's tab. Pages with one subject (a food, a recipe) name themselves through their breadcrumb
// (components/journey/Crumbs); every other address is named here. The server writes the same names into the first answer.
import { useEffect } from 'react';
import { useI18n, type Translate } from '@/lib/i18n';

const BRAND = 'Pathya';

function nameOf(path: string, translate: Translate): string | undefined {
  const names: Record<string, string> = {
    '/': '',
    '/plan': translate('nav.plan'),
    '/planner': translate('nav.meals'),
    '/fasting': translate('nav.fasting'),
    '/foods': translate('nav.foods'),
    '/recipes': translate('nav.recipes'),
    '/read': translate('nav.read'),
    '/medicines': translate('nav.medicines'),
    '/tools/bmi': translate('nav.bmi'),
    '/pricing': translate('tiers.title'),
    '/login': translate('auth.signIn'),
    '/register': translate('auth.signUp'),
    '/forgot': translate('auth.forgotTitle'),
    '/reset': translate('auth.resetTitle'),
    '/account': translate('auth.account'),
    '/welcome': translate('auth.account'),
  };
  return path.startsWith('/admin') ? translate('nav.admin') : names[path];
}

/** Names the tab after `name`; undefined leaves it as it is, '' is the front page. */
export function useTitle(name: string | undefined): void {
  const { translate } = useI18n();
  useEffect(() => {
    if (name !== undefined) document.title = name === '' ? translate('missing.front') : `${name} · ${BRAND}`;
  }, [name, translate]);
}

export function useRouteTitle(path: string): void {
  const { translate } = useI18n();
  useTitle(nameOf(path, translate));
}
