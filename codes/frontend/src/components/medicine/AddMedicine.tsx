// Writing down a medicine: search by brand or generic (two letters, as you type), or keep a name that is not listed; the dose in the
// doctor's words, the times of day, and how it stands to food (prefilled from the label when known). The app never suggests a dose.
import { useEffect, useState } from 'react';
import { Heading } from '@/components/kit/heading';
import { Plus } from '@/components/icons/page';
import { DatePicker } from '@/components/kit/datepicker';
import { FilterChip } from '@/components/kit/filterchip';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { endpoints, send } from '@/lib/api';
import { today } from '@/components/planner/portion';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import type { DayPart, FoodTiming, MedicineCard, MedicineDetail, MedicineHit, MedicineInput, MedicinePage } from '@/lib/types';

const TIMES: DayPart[] = ['morning', 'noon', 'evening', 'night'];
/** how many common medicines are offered before a word is typed */
const SUGGESTED = 8;
const TIMINGS: FoodTiming[] = ['empty_stomach', 'before_food', 'with_food', 'after_food', 'any'];

/** A library card as the search's own kind of hit, so a suggestion is picked the same way as a search result. */
function asHit(card: MedicineCard): MedicineHit {
  return { medicine_id: null, brand: null, company: null, strength: null, form: null, generic: { slug: card.slug, name: card.name, group_slug: card.group_slug, group: card.group, food_timing: card.food_timing, how_to_take: card.how_to_take, source: null } };
}

/** Search by brand or generic (anywhere in the name), with common medicines suggested before typing and, always at the end, a row to
    add what was typed as the person's own medicine: nothing is ever "not allowed", and what is not in the library is still kept. */
function Search({ taken, onPick, onOwn }: { taken: readonly string[]; onPick: (hit: MedicineHit) => void; onOwn: (name: string) => void }) {
  const { translate, lang } = useI18n();
  const [text, setText] = useState('');
  const [hits, setHits] = useState<MedicineHit[]>([]);
  const [suggested, setSuggested] = useState<MedicineHit[]>([]);
  const [searched, setSearched] = useState(false);
  const typed = text.trim();
  const offered = suggested.filter((hit) => !taken.includes(hit.generic.slug)).slice(0, SUGGESTED);
  useEffect(() => {
    void send<MedicinePage>(`/api/v1/library/medicines?lang=${lang}&sort=conflicts&limit=${SUGGESTED * 2}`, 'GET')
      .then((page) => setSuggested(page.items.map(asHit)))
      .catch(() => setSuggested([]));
  }, [lang]);
  useEffect(() => {
    setSearched(false);
    if (typed.length < 2) {
      setHits([]);
      return;
    }
    const timer = window.setTimeout(() => {
      void send<MedicineHit[]>(`/api/v1/medicines/search?q=${encodeURIComponent(typed)}&lang=${lang}`, 'GET')
        .then(setHits)
        .catch(() => setHits([]))
        .finally(() => setSearched(true));
    }, 200);
    return () => window.clearTimeout(timer);
  }, [typed, lang]);
  const choose = (hit: MedicineHit) => {
    onPick(hit);
    setText('');
  };
  return (
    <div className="grid gap-2">
      <Label htmlFor="med-search">{translate('meds.search')}</Label>
      <Input id="med-search" placeholder={translate('ph.medSearch')} value={text} onChange={(event) => setText(event.target.value)} autoComplete="off" maxLength={80} />
      {typed.length < 2 && offered.length > 0 && (
        <div className="grid gap-1.5" role="group" aria-label={translate('meds.suggested')}>
          <p className="text-footnote font-bold text-muted-foreground">{translate('meds.suggested')}</p>
          <div className="flex flex-wrap gap-2">
            {offered.map((hit) => (
              <button key={hit.generic.slug} type="button" className="chip press" onClick={() => choose(hit)}>
                <Plus size={13} aria-hidden /> {hit.generic.name}
              </button>
            ))}
          </div>
        </div>
      )}
      {typed.length >= 2 && (
        <ul role="listbox" aria-label={translate('meds.search')} className="grid max-h-80 overflow-y-auto overscroll-contain rounded-xl border bg-card">
          {hits.map((hit) => (
            <li key={`${hit.medicine_id ?? 'g'}-${hit.generic.slug}`}>
              <button type="button" onClick={() => choose(hit)} className="grid w-full gap-0.5 px-3.5 py-2.5 text-start transition-colors hover:bg-accent">
                <span className="text-subhead font-semibold">
                  {hit.brand ?? hit.generic.name} {hit.strength && <span className="font-normal text-muted-foreground">· {hit.strength}</span>}
                </span>
                <span className="text-footnote text-muted-foreground">
                  {hit.brand ? `${hit.generic.name} · ` : ''}
                  {hit.generic.group}
                  {hit.company ? ` · ${hit.company}` : ''}
                </span>
              </button>
            </li>
          ))}
          {searched && hits.length === 0 && <li className="px-3.5 py-2.5 text-footnote text-muted-foreground">{translate('meds.noMatch')}</li>}
          <li className="border-t">
            <button type="button" onClick={() => { onOwn(typed); setText(''); }} className="flex w-full items-center gap-2.5 px-3.5 py-3 text-start text-subhead font-semibold text-primary transition-colors hover:bg-accent">
              <Plus size={16} aria-hidden /> <span className="min-w-0 flex-1 truncate">{translate('meds.addOwn', { name: typed })}</span>
            </button>
          </li>
        </ul>
      )}
    </div>
  );
}

type Draft = { picked: MedicineHit | null; custom: string; dose: string; times: DayPart[]; timing: FoodTiming; started: string };
const NOTHING: Draft = { picked: null, custom: '', dose: '', times: [], timing: 'any', started: '' };

function inputOf({ picked, custom, dose, times, timing, started }: Draft): MedicineInput {
  const which = picked === null ? {} : picked.medicine_id === null ? { generic: picked.generic.slug } : { medicine_id: picked.medicine_id };
  return { ...which, custom_name: picked ? '' : custom, dose_text: dose, times, food_timing: timing, ...(started ? { started_on: started } : {}), note: '' };
}

type Props = Readonly<{ profile: number; /** slugs of what the person takes already: not suggested again */ taken: readonly string[]; /** slug of a medicine that is already chosen */ preset?: string | undefined; onAdded: () => void }>;

export function AddMedicine({ profile, taken, preset = '', onAdded }: Props) {
  const { translate, lang } = useI18n();
  const [draft, setDraft] = useState(NOTHING);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const { picked, custom, dose, times, timing, started } = draft;
  const set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next }));
  useEffect(() => {
    if (!preset) return;
    void send<MedicineDetail>(endpoints.medicine(preset, lang), 'GET')
      .then(({ generic }) => set({ picked: { medicine_id: null, brand: null, company: null, strength: null, form: null, generic }, timing: generic.food_timing }))
      .catch(() => undefined);
  }, [preset, lang]);
  const add = async () => {
    setBusy(true);
    setError('');
    try {
      await send(`/api/v1/me/profiles/${profile}/medicines`, 'POST', inputOf(draft));
      setDraft(NOTHING);
      onAdded();
    } catch (failure) {
      setError(whyRefused(failure, translate));
    } finally {
      setBusy(false);
    }
  };
  return (
    <section id="add-medicine" className="surface grid content-start gap-4 rounded-xl p-5 sm:p-6">
        <Heading icon={Plus} as="h2">{translate('meds.add')}</Heading>
        {picked || custom ? (
          <p className="flex flex-wrap items-center gap-2 rounded-xl bg-primary-soft p-3 text-subhead">
            <strong>{picked ? (picked.brand ?? picked.generic.name) : custom}</strong> {picked?.strength && `· ${picked.strength}`}
            <span className="text-muted-foreground">{picked ? picked.generic.group : translate('meds.own')}</span>
            <button type="button" className="ms-auto text-footnote font-semibold text-primary" onClick={() => set({ picked: null, custom: '' })}>{translate('meds.remove')}</button>
          </p>
        ) : (
          <Search taken={taken} onPick={(hit) => set({ picked: hit, custom: '', timing: hit.generic.food_timing })} onOwn={(name) => set({ picked: null, custom: name })} />
        )}
        <div className="grid items-start gap-4 sm:grid-cols-2">
          <div className="grid gap-1.5">
            <Label htmlFor="med-dose">{translate('meds.dose')}</Label>
            <Input id="med-dose" placeholder={translate('ph.dose')} value={dose} onChange={(event) => set({ dose: event.target.value })} />
          </div>
          <div className="grid gap-1.5">
            <Label htmlFor="med-start">{translate('meds.started')}</Label>
            <DatePicker id="med-start" label={translate('meds.started')} value={started} max={today()} onChange={(value) => set({ started: value })} clearable />
          </div>
        </div>
        <p className="-mt-2 text-footnote text-muted-foreground">{translate('meds.doseHint')}</p>
        <fieldset className="grid gap-2">
          <legend className="mb-0.5 text-footnote font-bold text-muted-foreground">{translate('meds.times')}</legend>
          <div className="flex flex-wrap gap-2">
            {TIMES.map((time) => (
              <FilterChip key={time} on={times.includes(time)} onClick={() => set({ times: times.includes(time) ? times.filter((item) => item !== time) : [...times, time] })} label={translate(`meds.timeOptions.${time}`)} />
            ))}
          </div>
        </fieldset>
        <fieldset className="grid gap-2">
          <legend className="mb-0.5 text-footnote font-bold text-muted-foreground">{translate('meds.food')}</legend>
          <div role="radiogroup" aria-label={translate('meds.food')} className="flex flex-wrap gap-2">
            {TIMINGS.map((value) => (
              <FilterChip key={value} on={timing === value} onClick={() => set({ timing: value })} label={translate(`meds.foodOptions.${value}`)} />
            ))}
          </div>
        </fieldset>
        {error && <p role="alert" className="text-footnote text-avoid-ink">{error}</p>}
        <Button onClick={() => void add()} state={busy ? 'busy' : 'idle'} disabled={!picked && !custom.trim()} className="w-fit">
          {translate('meds.add')}
        </Button>
    </section>
  );
}
