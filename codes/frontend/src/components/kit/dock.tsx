// The page's own contents at the foot of a long page on a laptop: a bead for each part. The beads fill as far as one has read, and the
// part being read opens out with its name; a pointer over another bead shows that name. A phone has its tab bar there instead.
import { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { ArrowLeft } from '@/components/icons';
import { useI18n } from '@/lib/i18n';
import { reducedMotion } from '@/lib/utils';

export type DockPart = { id: string; label: string };

/** the bar comes once the first screen is left */
const SHOW_AFTER = 360;
const SETTLE_MS = 250;

const partOf = (id: string): Element | null => {
  const node = document.getElementById(id);
  return node?.closest('section') ?? node;
};

function useScrolledPast(limit: number): boolean {
  const [past, setPast] = useState(false);
  useEffect(() => {
    const read = () => setPast(window.scrollY > limit);
    read();
    window.addEventListener('scroll', read, { passive: true });
    return () => window.removeEventListener('scroll', read);
  }, [limit]);
  return past;
}

/** Which parts are on the page now (some arrive as it is read), and the one across the upper middle of the window. */
function useReading(ids: string): { present: string[]; here: string } {
  const [present, setPresent] = useState<string[]>([]);
  const [here, setHere] = useState('');
  useEffect(() => {
    let timer = 0;
    const look = () => setPresent((now) => {
      const next = ids.split(' ').filter((id) => partOf(id));
      return next.join() === now.join() ? now : next;
    });
    look();
    const watch = new MutationObserver(() => {
      window.clearTimeout(timer);
      timer = window.setTimeout(look, SETTLE_MS);
    });
    watch.observe(document.querySelector('main') ?? document.body, { childList: true, subtree: true });
    return () => {
      window.clearTimeout(timer);
      watch.disconnect();
    };
  }, [ids]);
  useEffect(() => {
    const nodes = new Map(present.map((id) => [partOf(id), id]));
    const spy = new IntersectionObserver((entries) => {
      const seen = entries.find((entry) => entry.isIntersecting);
      if (seen) setHere(nodes.get(seen.target) ?? '');
    }, { rootMargin: '-32% 0px -67% 0px' });
    nodes.forEach((_, node) => node && spy.observe(node));
    return () => spy.disconnect();
  }, [present]);
  return { present, here };
}

const behavior = (): ScrollBehavior => (reducedMotion() ? 'auto' : 'smooth');

export function PageDock({ parts }: { parts: DockPart[] }) {
  const { translate } = useI18n();
  const live = useScrolledPast(SHOW_AFTER);
  const { present, here } = useReading(parts.map((part) => part.id).join(' '));
  const reached = present.indexOf(here);
  return createPortal(
    <div className="beads no-print" data-live={live || undefined} inert={!live}>
      <nav aria-label={translate('dock.parts')}>
        {parts.filter((part) => present.includes(part.id)).map(({ id, label }, index) => (
          <button key={id} type="button" data-read={index < reached || undefined} aria-current={id === here ? 'true' : undefined} onClick={() => partOf(id)?.scrollIntoView({ behavior: behavior(), block: 'start' })}>
            <span className="bead" aria-hidden />
            <span className="bead-name">{label}</span>
          </button>
        ))}
      </nav>
      <button type="button" className="beads-top" aria-label={translate('dock.top')} title={translate('dock.top')} onClick={() => window.scrollTo({ top: 0, behavior: behavior() })}>
        <ArrowLeft size={17} className="rotate-90" />
      </button>
    </div>,
    document.body,
  );
}
