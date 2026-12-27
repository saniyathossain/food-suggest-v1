// How somebody feels, as one row of pills (a radio group): pressing one brings a dish at once. The words and signs are the server's.
import { useEffect, useState } from 'react';
import { Icon } from '@/components/icons';
import { Shuffle } from '@/components/icons/page';
import { Bone } from '@/components/kit/ink';
import { useI18n } from '@/lib/i18n';
import type { Mood } from '@/lib/types';

const WAITING = 11;
/** On a slow line the words come in the system's letters. */
const LETTERS_MS = 1200;

type Props = Readonly<{ moods: Mood[] | undefined; chosen: string | null; isAsked: boolean; onChoose: (mood: string | null) => void }>;

/** The pills wrap by the width of their words, so they wait for the letters: a row that comes and goes again would push the page about. */
function useLetters(): boolean {
  const [isHere, setIsHere] = useState(() => document.fonts?.status !== 'loading');
  useEffect(() => {
    if (isHere) return;
    const show = () => setIsHere(true);
    const late = window.setTimeout(show, LETTERS_MS);
    void document.fonts.ready.then(show);
    return () => window.clearTimeout(late);
  }, [isHere]);
  return isHere;
}

export function Moods({ moods, chosen, isAsked, onChoose }: Props) {
  const { translate } = useI18n();
  const isLettered = useLetters();
  if (!moods || !isLettered) {
    return (
      <div className="grid gap-4" aria-hidden>
        <div className="idea-moods">{Array.from({ length: WAITING }, (_, at) => <Bone key={at} className="h-11 w-38 rounded-full" />)}</div>
        <Bone className="h-[1.375rem] w-64 max-w-full rounded" />
      </div>
    );
  }
  const current = moods.find((mood) => mood.slug === chosen);
  const isAny = isAsked && chosen === null;
  return (
    <>
      <div role="group" aria-labelledby="idea-mood" className="idea-moods">
        {moods.map((mood) => (
          <button key={mood.slug} type="button" aria-pressed={mood.slug === chosen} title={mood.lead} onClick={() => onChoose(mood.slug)} className="chip idea-mood press">
            <Icon name={mood.icon} size={19} /> {mood.name}
          </button>
        ))}
        <button type="button" aria-pressed={isAny} title={translate('idea.anyLead')} onClick={() => onChoose(null)} className="chip idea-mood press">
          <Shuffle size={19} /> {translate('idea.any')}
        </button>
      </div>
      <p className="text-subhead text-muted-foreground" aria-live="polite">{current?.lead ?? translate(isAny ? 'idea.anyLead' : 'idea.empty')}</p>
    </>
  );
}
