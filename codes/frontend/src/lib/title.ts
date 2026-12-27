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
    '/recipes/make': translate('maker.title'),
    '/recipes/idea': translate('idea.title'),
    '/recipes/idea/cook': translate('idea.title'),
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

/** The server wrote a fuller name for the page that was asked for ("Rui fish: calories, …"); it stands while that page and its language are open. */
const isSaid = (lang: string): boolean => document.documentElement.dataset.said === `${lang} ${location.pathname}`;

/** Names the tab after `name`; undefined leaves it as it is, '' is the front page. */
export function useTitle(name: string | undefined): void {
  const { translate, lang } = useI18n();
  useEffect(() => {
    if (name !== undefined && !isSaid(lang)) document.title = name === '' ? translate('missing.front') : `${name} · ${BRAND}`;
  }, [name, translate, lang]);
}

/** What the server told search engines about the first page belongs to that page only: the address follows, the links to its two languages go. */
function followAddress(path: string): void {
  const canonical = document.querySelector<HTMLLinkElement>('link[rel="canonical"]');
  if (!canonical || new URL(canonical.href).pathname === path) return;
  canonical.href = new URL(path, canonical.href).href;
  document.querySelectorAll('link[rel="alternate"][hreflang]').forEach((link) => link.remove());
  delete document.documentElement.dataset.said;
}

export function useRouteTitle(path: string): void {
  const { translate } = useI18n();
  useEffect(() => followAddress(path), [path]);
  useTitle(nameOf(path, translate));
}
