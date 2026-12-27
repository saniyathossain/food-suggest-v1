// Today. Signed out: the public front page (pages/home/Landing: hero, how it works, try the builder, recipes, reading, a sign-up
// band). Signed in: the person's own dashboard (pages/home/Dashboard: schedule, next meal, report tiles, their eat-more list,
// their plan card) — built from their saved plan. While the session is checked, this device's last answer picks the page.
import { Suspense } from 'react';
import { MemberBones } from '@/components/kit/routebones';
import { useAuth, wasSignedIn } from '@/lib/auth';
import type { Bootstrap } from '@/lib/types';
import { pages } from './all';
import { Landing } from './home/Landing';

export default function Home({ boot }: { boot: Bootstrap }) {
  const auth = useAuth();
  // until /auth/me answers, trust this device's last answer: a visitor gets the landing page at once (first paint), a member the
  // dashboard's placeholders
  const status = auth.status === 'loading' ? (wasSignedIn() ? 'loading' : 'out') : auth.status;
  return (
    <main>
      <div className="page grid gap-12 pt-6 lg:gap-14">
        {status === 'loading' && <MemberBones />}
        {status === 'out' && <Landing boot={boot} />}
        {status === 'in' && (
          <Suspense fallback={<MemberBones />}>
            {/* a chunk of its own: a visitor (the first load that is measured) never downloads it */}
            <pages.Dashboard.Page boot={boot} />
          </Suspense>
        )}
      </div>
    </main>
  );
}
