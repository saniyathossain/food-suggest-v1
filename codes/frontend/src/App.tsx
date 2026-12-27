// The shell: the floating top bar, the outage screen, toasts, Spotlight (⌘K / Ctrl+K / "/"), and the page for the path. Only Today
// ships in the first bundle; every other page loads on demand, and all of them are fetched once the browser is idle, so a later
// outage never strands navigation. While a page's code or first data is on the way, a skeleton shaped like that page holds its place.
import { lazy, Suspense, useEffect, useState } from 'react';
import { loadIconNames } from '@/components/icons';
import { ErrorBox } from '@/components/kit/loaderror';
import { ErrorBoundary } from '@/components/ErrorBoundary';
import { RouteBones } from '@/components/kit/routebones';
import { extra } from '@/lib/extra';
import { MenuBar } from '@/components/MenuBar';
import { TabBar } from '@/components/TabBar';
import { OutageScreen } from '@/components/Outage';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { useAuth } from '@/lib/auth';
import { goToPart, match, navigate, usePath } from '@/lib/router';
import { useSettled } from '@/lib/settled';
import { useRouteTitle } from '@/lib/title';
import type { Bootstrap } from '@/lib/types';
import { pages, quietly } from '@/pages/all';
import Home from '@/pages/Home';

const Counting = extra(() => import('@/components/Counting'));
const MealLayer = extra(() => import('@/components/island/MealLayer'));
const ConfirmHost = extra(() => import('@/components/kit/confirmhost').then((module) => ({ default: module.ConfirmHost })));
const ToastLayer = extra(() => import('@/components/kit/toast').then((module) => ({ default: module.ToastLayer })));
const Spotlight = lazy(() => import('@/components/Spotlight').then((module) => ({ default: module.Spotlight })));

const chunks = [
  () => import('@/components/OutageCard'),
  () => import('@/pages/home/Builder'),
  () => import('@/pages/home/More'),
  () => import('@/components/MenuSheet'),
  () => import('@/lib/switching'),
  ...quietly,
  () => import('@/components/Spotlight'),
  () => import('@/components/ConditionsMenu'),
  loadIconNames,
];

/** Fetch every page's code once the first page is up. */
function whenIdle(): void {
  const run = () => {
    chunks.forEach((load) => void load().catch(() => undefined));
  };
  // After the page's own load plus a breath: a hundred chunk requests at first paint compete with the hero image and the first data call.
  const later = () => window.setTimeout(() => (window.requestIdleCallback ? window.requestIdleCallback(run, { timeout: 4000 }) : run()), 2500);
  if (document.readyState === 'complete') later();
  else window.addEventListener('load', later, { once: true });
}

/** Pages behind sign-in: signed out goes to /login and comes back after. */
function Signed({ next, children }: { next: string; children: React.ReactNode }) {
  const auth = useAuth();
  useEffect(() => {
    if (auth.status === 'out') navigate(`/login?next=${encodeURIComponent(next)}`);
  }, [auth.status, next]);
  return auth.status === 'in' ? <>{children}</> : <RouteBones path={next} />;
}

function Screen({ boot, path }: { boot: Bootstrap; path: string }) {
  const condition = match('/condition/:slug', path);
  if (condition?.slug) return <pages.Condition.Page key={condition.slug} slug={condition.slug} />;
  const food = match('/food/:slug', path);
  if (food?.slug) return <pages.Food.Page key={food.slug} slug={food.slug} />;
  const cook = match('/recipe/:slug/cook', path);
  if (cook?.slug) return <pages.Cook.Page key={cook.slug} slug={cook.slug} />;
  const recipe = match('/recipe/:slug', path);
  if (recipe?.slug) return <pages.Recipe.Page key={recipe.slug} slug={recipe.slug} />;
  const article = match('/read/:slug', path);
  if (article?.slug) return <pages.Article.Page key={article.slug} slug={article.slug} />;
  const medicine = match('/medicines/:slug', path);
  if (medicine?.slug) return <pages.Medicine.Page key={medicine.slug} slug={medicine.slug} />;
  if (path === '/medicines') return <pages.Medicines.Page />;
  if (path === '/recipes') return <pages.Recipes.Page />;
  if (path === '/recipes/idea') return <pages.Idea.Page boot={boot} />;
  if (path === '/recipes/idea/cook') return <pages.IdeaCook.Page />;
  if (path === '/recipes/make') return <pages.RecipeMaker.Page />;
  if (path === '/login') return <pages.Auth.Page mode="login" />;
  if (path === '/register') return <pages.Auth.Page mode="register" />;
  if (path === '/forgot') return <pages.Auth.Page mode="forgot" canMail={boot.can_mail} />;
  if (path === '/reset') return <pages.Auth.Page mode="reset" />;
  if (path === '/pricing') return <pages.Pricing.Page />;
  if (path === '/account' || path === '/welcome') return <Signed next={path}><pages.Account.Page boot={boot} welcome={path === '/welcome'} /></Signed>;
  if (path === '/read') return <pages.Read.Page />;
  if (path === '/tools/bmi') return <pages.Bmi.Page />;
  if (path === '/plan') return <pages.Plan.Page boot={boot} />;
  if (path === '/fasting') return <pages.Fasting.Page />;
  if (path === '/planner') return <Signed next={path}><pages.Planner.Page /></Signed>;
  if (path === '/foods') return <pages.Foods.Page boot={boot} />;
  if (path === '/admin' || path.startsWith('/admin/')) return <pages.Admin.Page />;
  if (path === '/') return <Home boot={boot} />;
  return <pages.NotFound.Page />;
}

function useSpotlightKeys(): [boolean, (open: boolean) => void] {
  const [open, setOpen] = useState(false);
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      const typing = event.target instanceof HTMLElement && (/^(INPUT|TEXTAREA|SELECT)$/.test(event.target.tagName) || event.target.isContentEditable);
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        setOpen((now) => !now);
        return;
      }
      if (event.key !== '/' || typing) return;
      event.preventDefault();
      setOpen(true);
    };
    const onOpen = () => setOpen(true);
    window.addEventListener('keydown', onKey);
    window.addEventListener('spotlight:open', onOpen);
    return () => {
      window.removeEventListener('keydown', onKey);
      window.removeEventListener('spotlight:open', onOpen);
    };
  }, []);
  return [open, setOpen];
}

/** The first stop of the Tab key: over the bar, straight to the page. */
function SkipLink() {
  const { translate } = useI18n();
  const skip = () => {
    const main = document.querySelector('main');
    main?.setAttribute('tabindex', '-1');
    main?.focus();
  };
  return (
    <button type="button" onClick={skip} className="skip-link main-key">
      {translate('missing.skip')}
    </button>
  );
}

export default function App() {
  const { lang } = useI18n();
  const path = usePath();
  const { data: boot, error } = useResource<Bootstrap>(endpoints.bootstrap(lang));
  const [spotlight, setSpotlight] = useSpotlightKeys();
  const settled = useSettled();
  useRouteTitle(path);
  useEffect(whenIdle, []);
  useEffect(() => {
    goToPart(location.hash.slice(1));
  }, []);
  const bones = <RouteBones path={path} />;
  return (
    <>
      <SkipLink />
      <MenuBar boot={boot} />
      <TabBar />
      <OutageScreen />
      {settled && (
        <Suspense fallback={null}>
          <ConfirmHost />
          <ToastLayer />
        </Suspense>
      )}
      {spotlight && (
        <Suspense fallback={null}>
          <Spotlight boot={boot} onClose={() => setSpotlight(false)} />
        </Suspense>
      )}
      {error && !boot && (
        <main className="page">
          <ErrorBox />
        </main>
      )}
      {!boot && !error && bones}
      {boot && (
        <ErrorBoundary resetKey={path}>
          <Suspense fallback={bones}>
            <Screen boot={boot} path={path} />
          </Suspense>
        </ErrorBoundary>
      )}
      {boot?.counting.is_on && settled && (
        <Suspense fallback={null}>
          <Counting />
        </Suspense>
      )}
      {boot && settled && !path.startsWith('/admin') && (
        <Suspense fallback={null}>
          <MealLayer boot={boot} />
        </Suspense>
      )}
    </>
  );
}
