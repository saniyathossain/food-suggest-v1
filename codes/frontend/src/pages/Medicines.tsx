// Medicines, a place of their own in three parts: what one takes over the day, whether some go together, and every medicine of the library.
// The part stands in the address (`?part=`). A visitor starts at the library, a member at their own.
import { useEffect, useState } from 'react';
import { Pill } from '@/components/icons/page';
import { PageHead } from '@/components/kit/pagehead';
import { Library } from '@/components/medicine/Library';
import { Mine } from '@/components/medicine/Mine';
import { Together } from '@/components/medicine/Together';
import { Disclaimer } from '@/components/Sources';
import { Segmented } from '@/components/ui/segmented';
import { asked, setAsked } from '@/lib/address';
import { wasSignedIn } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';

const PARTS = ['mine', 'check', 'all'] as const;
type Part = (typeof PARTS)[number];

const BODY: Record<Part, () => React.ReactNode> = { mine: Mine, check: Together, all: Library };

const partNow = (): Part => PARTS.find((part) => part === asked('part')) ?? (wasSignedIn() ? 'mine' : 'all');

export default function Medicines() {
  const { translate } = useI18n();
  const [part, setPart] = useState(partNow);
  // a link to another part while the page is open
  useEffect(() => {
    const follow = () => setPart(partNow());
    window.addEventListener('pathya:navigate', follow);
    window.addEventListener('popstate', follow);
    return () => {
      window.removeEventListener('pathya:navigate', follow);
      window.removeEventListener('popstate', follow);
    };
  }, []);
  const open = (next: Part) => {
    setAsked('part', next);
    setPart(next);
  };
  const Body = BODY[part];
  return (
    <main className="page grid grid-cols-[minmax(0,1fr)] gap-6">
      <PageHead icon={Pill} color="var(--tone-teal)" title={translate('library.title')} lead={translate('library.pageLead')} />
      <Segmented className="med-parts" label={translate('library.part')} value={part} onChange={open} options={PARTS.map((value) => ({ value, label: translate(`library.parts.${value}`) }))} />
      <Body key={part} />
      <Disclaimer />
    </main>
  );
}
