// What Spotlight can find: pages, conditions and actions (instant, local), foods (from the API as you type, debounced and cached),
// and the last five things opened. Kept apart from the panel so each stays small.
import { useEffect, useMemo, useState, type ReactNode } from 'react';
import { CalendarDays, CategoryIcon, Home, Icon, KeyRound, LayoutGrid, Moon, Scale, Foods, Sparkles, Sun } from '@/components/icons';
import { BookOpen, Cake, CookingPot, ListChecks, Pill, ChefHat, Languages, Lock } from '@/components/icons/page';
import { endpoints, getJson } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import { navigate } from '@/lib/router';
import { switchLang, switchTheme } from '@/lib/switching';
import { useIsStaff, useMoreHits } from '@/components/spotlightIndex';
import type { Bootstrap, FoodSearch, PostCard, RecipeCard } from '@/lib/types';

export interface Hit {
  id: string;
  group: string;
  label: string;
  hint?: string | undefined;
  /** other names people search it by, in either language; not shown */
  words?: string | undefined;
  icon: ReactNode;
  tone?: string | undefined;
  run: () => void;
}

const RECENT_KEY = 'pathya.spotlight';

export function readRecent(): string[] {
  try {
    return JSON.parse(localStorage.getItem(RECENT_KEY) ?? '[]') as string[];
  } catch {
    return [];
  }
}

export function remember(label: string): void {
  try {
    localStorage.setItem(RECENT_KEY, JSON.stringify([label, ...readRecent().filter((item) => item !== label)].slice(0, 5)));
  } catch {
    // private mode: nothing to remember
  }
}

const normal = (text: string) => text.normalize('NFC').toLowerCase();

function useFoodHits(query: string, open: boolean): FoodSearch[] {
  const { lang } = useI18n();
  const [foods, setFoods] = useState<FoodSearch[]>([]);
  useEffect(() => {
    const term = query.trim();
    if (!open || term.length < 2) {
      setFoods([]);
      return;
    }
    let live = true;
    const timer = window.setTimeout(() => {
      getJson<FoodSearch[]>(endpoints.foods(lang, term, ''))
        .then((items) => live && setFoods(items.slice(0, 6)))
        .catch(() => live && setFoods([]));
    }, 140);
    return () => {
      live = false;
      window.clearTimeout(timer);
    };
  }, [query, open, lang]);
  return foods;
}

/** Articles and recipes: their lists are small and cached by the API layer, fetched once when the search opens, filtered here. */
function useContentLists(open: boolean): { posts: PostCard[]; recipes: RecipeCard[] } {
  const { lang } = useI18n();
  const [lists, setLists] = useState<{ posts: PostCard[]; recipes: RecipeCard[] }>({ posts: [], recipes: [] });
  useEffect(() => {
    if (!open) return;
    let live = true;
    void Promise.all([getJson<PostCard[]>(endpoints.posts(lang)).catch(() => []), getJson<RecipeCard[]>(endpoints.recipes(lang)).catch(() => [])]).then(([posts, recipes]) => {
      if (live) setLists({ posts, recipes });
    });
    return () => {
      live = false;
    };
  }, [open, lang]);
  return lists;
}

export function useHits(boot: Bootstrap | undefined, query: string, open: boolean): Hit[] {
  const { translate, lang } = useI18n();
  const { theme } = usePrefs();
  const isStaff = useIsStaff();
  const foods = useFoodHits(query, open);
  const content = useContentLists(open);
  const { hits: more, level } = useMoreHits(open, normal(query.trim()), normal);
  return useMemo<Hit[]>(() => {
    const go = (path: string) => () => navigate(path);
    const pages: Hit[] = [
      { id: 'p-home', group: translate('spotlight.pages'), label: translate('nav.today'), icon: <Home size={19} />, run: go('/') },
      { id: 'p-plan', group: translate('spotlight.pages'), label: translate('nav.plan'), icon: <CalendarDays size={19} />, run: go('/plan') },
      { id: 'p-treat', group: translate('spotlight.pages'), label: translate('treat.title'), hint: translate('treat.lead'), words: translate('treat.search'), icon: <Cake size={19} />, run: go('/plan#plan-treat') },
      { id: 'p-fasting', group: translate('spotlight.pages'), label: translate('fastYear.title'), icon: <Moon size={19} />, run: go('/fasting') },
      { id: 'p-foods', group: translate('spotlight.pages'), label: translate('nav.foods'), icon: <Foods size={19} />, run: go('/foods') },
      { id: 'p-recipes', group: translate('spotlight.pages'), label: translate('nav.recipes'), icon: <ChefHat size={19} />, run: go('/recipes') },
      { id: 'p-make', group: translate('spotlight.pages'), label: translate('maker.title'), hint: translate('maker.openLead'), icon: <CookingPot size={19} />, run: go('/recipes/make') },
      { id: 'p-idea', group: translate('spotlight.pages'), label: translate('idea.title'), hint: translate('idea.openLead'), words: translate('idea.search'), icon: <Sparkles size={19} />, run: go('/recipes/idea') },
      { id: 'p-read', group: translate('spotlight.pages'), label: translate('nav.read'), icon: <BookOpen size={19} />, run: go('/read') },
      { id: 'p-bmi', group: translate('spotlight.pages'), label: translate('bmi.title'), icon: <Scale size={19} />, run: go('/tools/bmi') },
      { id: 'p-medicines', group: translate('spotlight.pages'), label: translate('nav.medicines'), icon: <Pill size={19} />, run: go('/medicines') },
      { id: 'p-meals', group: translate('spotlight.pages'), label: translate('nav.meals'), icon: <ListChecks size={19} />, run: go('/planner') },
      ...(isStaff ? [{ id: 'p-admin', group: translate('spotlight.pages'), label: translate('nav.admin'), icon: <KeyRound size={19} />, run: go('/admin') }] : []),
    ];
    const conditions: Hit[] = (boot?.conditions ?? []).map((condition) => ({
      id: `c-${condition.slug}`,
      group: translate('nav.conditions'),
      label: condition.name,
      hint: condition.summary,
      icon: <Icon name={condition.icon} size={18} />,
      run: go(`/condition/${condition.slug}`),
    }));
    const dark = theme === 'dark';
    const actions: Hit[] = [
      { id: 'a-lang', group: translate('spotlight.actions'), label: lang === 'en' ? 'বাংলায় দেখুন' : 'Switch to English', icon: <Languages size={19} />, run: () => switchLang(lang === 'en' ? 'bn' : 'en') },
      { id: 'a-theme', group: translate('spotlight.actions'), label: dark ? translate('theme.light') : translate('theme.dark'), icon: dark ? <Sun size={19} /> : <Moon size={19} />, run: () => switchTheme(dark ? 'light' : 'dark') },
      { id: 'a-build', group: translate('spotlight.actions'), label: translate('home.build'), icon: <LayoutGrid size={19} />, run: go('/plan') },
    ];
    const foodHits: Hit[] = foods.map((food) => ({
      id: `f-${food.slug}`,
      group: translate('nav.foods'),
      label: food.name,
      hint: boot?.categories.find((item) => item.slug === food.category)?.name,
      icon: <CategoryIcon slug={food.category} size={18} />,
      run: go(`/food/${food.slug}`),
    }));
    const term = normal(query.trim());
    const matches = (...parts: string[]) => normal(parts.join(' ')).includes(term);
    const articleHits: Hit[] = !term || level < 2 ? [] : content.posts.filter((post) => matches(post.title, post.excerpt, post.tags.join(' '))).slice(0, 4).map((post) => ({
      id: `a-${post.slug}`,
      group: translate('spotlight.articles'),
      label: post.title,
      hint: post.excerpt,
      icon: <BookOpen size={18} />,
      run: go(`/read/${post.slug}`),
    }));
    const recipeHits: Hit[] = !term ? [] : content.recipes.filter((recipe) => matches(recipe.title, recipe.summary)).slice(0, 4).map((recipe) => ({
      id: `rc-${recipe.slug}`,
      group: translate('spotlight.recipes'),
      label: recipe.title,
      hint: recipe.summary,
      icon: <ChefHat size={18} />,
      run: go(`/recipe/${recipe.slug}`),
    }));
    const local = [...pages, ...conditions, ...actions].filter((hit) => !term || normal(hit.label).includes(term) || normal(`${hit.hint ?? ''} ${hit.words ?? ''}`).includes(term));
    // a tier that does not reach everything says so, once, at the end: what it searches and where to go for more
    const locked: Hit[] = level >= 3 ? [] : [{ id: 'locked', group: translate('tiers.upgrade'), label: translate('spotlight.locked'), hint: translate('spotlight.lockedHint', { what: level < 2 ? translate('spotlight.lockedFoods') : translate('spotlight.lockedMore') }), icon: <Lock size={18} />, run: go('/account') }];
    if (term) return [...local, ...foodHits, ...more, ...recipeHits, ...articleHits, ...locked];
    const recent = readRecent()
      .map((label) => [...pages, ...conditions].find((hit) => hit.label === label))
      .filter((hit): hit is Hit => hit !== undefined)
      .map((hit) => ({ ...hit, id: `r-${hit.id}`, group: translate('spotlight.recent') }));
    return [...recent, ...local];
  }, [boot, foods, content, more, level, query, translate, lang, theme, isStaff]);
}
