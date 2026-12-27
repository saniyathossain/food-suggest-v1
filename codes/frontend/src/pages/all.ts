// Every page but Today, each a chunk of its own, and which of them an address needs.
import { loadAdminWords } from '@/lib/i18n';
import { onDemand } from '@/lib/ondemand';
import { readPrefs } from '@/lib/prefs';
import { isCooking } from '@/lib/section';

export const pages = {
  Condition: onDemand(() => import('@/pages/Condition')),
  Plan: onDemand(() => import('@/pages/Plan')),
  Fasting: onDemand(() => import('@/pages/Fasting')),
  Foods: onDemand(() => import('@/pages/Foods')),
  Food: onDemand(() => import('@/pages/Food')),
  Planner: onDemand(() => import('@/pages/Planner')),
  Medicines: onDemand(() => import('@/pages/Medicines')),
  Medicine: onDemand(() => import('@/pages/Medicine')),
  Bmi: onDemand(() => import('@/pages/Bmi')),
  Recipes: onDemand(() => import('@/pages/Recipes')),
  Recipe: onDemand(() => import('@/pages/Recipe')),
  Cook: onDemand(() => import('@/pages/Cook')),
  Idea: onDemand(() => import('@/pages/Idea')),
  IdeaCook: onDemand(() => import('@/pages/IdeaCook')),
  RecipeMaker: onDemand(() => import('@/pages/RecipeMaker')),
  Auth: onDemand(() => import('@/pages/Auth')),
  Account: onDemand(() => import('@/pages/Account')),
  Pricing: onDemand(() => import('@/pages/Pricing')),
  Read: onDemand(() => import('@/pages/Read')),
  Article: onDemand(() => import('@/pages/Article')),
  NotFound: onDemand(() => import('@/pages/NotFound')),
  Dashboard: onDemand(async () => ({ default: (await import('@/pages/home/Dashboard')).Dashboard })),
  Admin: onDemand(async () => (await Promise.all([import('@/pages/Admin'), loadAdminWords(readPrefs().lang)]))[0]),
};

type Name = keyof typeof pages;

const SECTIONS: Record<string, Name> = {
  plan: 'Plan', planner: 'Planner', fasting: 'Fasting', foods: 'Foods', recipes: 'Recipes', read: 'Read', medicines: 'Medicines', tools: 'Bmi',
  pricing: 'Pricing', login: 'Auth', register: 'Auth', forgot: 'Auth', reset: 'Auth', account: 'Account', welcome: 'Account', admin: 'Admin',
};
const ONE_OF: Record<string, Name> = { condition: 'Condition', food: 'Food', recipe: 'Recipe', recipes: 'RecipeMaker', read: 'Article', medicines: 'Medicine' };

/** The code an address needs, so that it is here before the first draw. Today's own code is in the app's first file. */
export async function pageCode(path: string): Promise<void> {
  const [section = '', one] = path.split('/').filter(Boolean);
  const name = isCooking(path) ? (section === 'recipes' ? 'IdeaCook' : 'Cook') : path === '/recipes/idea' ? 'Idea' : section ? (one ? ONE_OF[section] : undefined) ?? SECTIONS[section] : undefined;
  if (name) await pages[name].load();
}

/** Fetched quietly once the first page is up; the admin's only by who opens it. */
export const quietly = Object.entries(pages).filter(([name]) => name !== 'Admin' && name !== 'Dashboard').map(([, page]) => page.load);
