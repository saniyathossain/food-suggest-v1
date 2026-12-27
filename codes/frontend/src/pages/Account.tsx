// My account: everyone on the account (self and family, as many as the tier allows) and, for the chosen person, tabs for
// About & conditions, Medicines and History; then the plan and payments. Right after signing up it opens as the welcome steps: details first, then
// medicines, then the plan.
import { PageHead } from '@/components/kit/pagehead';
import { useCallback, useEffect, useRef, useState } from 'react';
import { Billing } from '@/components/account/Billing';
import { BloodPressureCard } from '@/components/account/BloodPressureCard';
import { LabsPanel } from '@/components/account/LabsPanel';
import { MedicinesPanel } from '@/components/account/MedicinesPanel';
import { PersonForm } from '@/components/account/PersonForm';
import { UpgradeCard } from '@/components/account/Upgrade';
import { WelcomeSteps } from '@/components/journey/WelcomeSteps';
import { RouteBones } from '@/components/kit/routebones';
import { toast } from '@/components/kit/toast';
import { ChartLine, Lock, LogOut, Pill, Plus, Users } from '@/components/icons/page';
import { UserRound } from '@/components/icons';
import { Button } from '@/components/ui/button';
import { Segmented } from '@/components/ui/segmented';
import { send } from '@/lib/api';
import { confirmDialog } from '@/lib/confirm';
import { feature, useAuth } from '@/lib/auth';
import { carryFasting } from '@/lib/guestfasts';
import { useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import { navigate } from '@/lib/router';
import { leave } from '@/lib/signout';
import type { Bootstrap, Person } from '@/lib/types';

type Tab = 'about' | 'medicines' | 'history';
const TABS: Tab[] = ['about', 'medicines', 'history'];

/** The part of the page the address asks for: ?tab=medicines, ?tab=history, ?tab=billing. */
const asked = () => new URLSearchParams(window.location.search).get('tab');
const tabOf = (word: string | null): Tab => TABS.find((item) => item === word) ?? 'about';
const remember = (tab: Tab) => window.history.replaceState(window.history.state, '', tab === 'about' ? window.location.pathname : `${window.location.pathname}?tab=${tab}`);

/** Follows the account menu's links while the page is already open, and brings the plan and payments into view when they are asked for. */
function useAskedPart(ready: boolean, open: (tab: Tab) => void) {
  useEffect(() => {
    if (!ready) return;
    const follow = () => {
      if (asked() !== 'billing') return open(tabOf(asked()));
      document.getElementById('billing')?.scrollIntoView({ block: 'start' });
      remember('about');
    };
    if (asked()) follow();
    window.addEventListener('pathya:navigate', follow);
    return () => window.removeEventListener('pathya:navigate', follow);
  }, [ready, open]);
}

export default function Account({ boot, welcome = false }: { boot: Bootstrap; welcome?: boolean }) {
  const { translate, words, lang, num } = useI18n();
  const { me } = useAuth();
  const prefs = usePrefs();
  const [people, setPeople] = useState<Person[] | null>(null);
  const [chosen, setChosen] = useState<number | 'new' | null>(null);
  const wanted = new URLSearchParams(window.location.search).get('medicine') ?? '';
  const [tab, setTab] = useState<Tab>(wanted ? 'medicines' : tabOf(asked()));
  const [version, setVersion] = useState(0);
  const dirty = useRef(false);
  const onDirty = useCallback((now: boolean) => {
    dirty.current = now;
  }, []);
  useAskedPart(Boolean(me && people) && !welcome, setTab);
  const load = useCallback(async () => {
    const rows = await send<Person[]>(`/api/v1/me/profiles?lang=${lang}`, 'GET');
    setPeople(rows);
    setChosen((now) => (now === 'new' || (typeof now === 'number' && rows.some((row) => row.id === now)) ? now : rows[0]?.id ?? 'new'));
  }, [lang]);
  useEffect(() => {
    void load();
  }, [load]);
  if (!me || !people) return <RouteBones path={welcome ? '/welcome' : '/account'} />;
  const person = typeof chosen === 'number' ? people.find((row) => row.id === chosen) ?? null : null;
  const cap = feature(me, 'profiles');
  const full = cap >= 0 && people.length >= cap;
  // the quick builder on Today saved a draft on this device: use it to start the first profile
  const draft = prefs.profile;
  const seed: Person | null =
    person ??
    (people.length === 0 && draft
      ? { id: 0, name: me.name, relation: 'me', birth_year: new Date().getFullYear() - draft.age, age: draft.age, gender: draft.gender, country: draft.country, pregnancy: 'none', mode: draft.mode ?? 'everyday', height_cm: null, waist_cm: null, activity: null, sleep_hours: null, budget: null, place: draft.place ?? null, time_method: draft.time_method ?? null, night: draft.night ?? null, allergens: [], allergies: [], surgeries: [], conditions: boot.conditions.filter((item) => draft.conditions.includes(item.slug)).map((item) => ({ condition: { slug: item.slug, name: item.name, icon: item.icon, color: item.color }, diagnosed_year: null })), medicines: [], labs: [], madhab: null, fasts: [] }
      : null);
  const saved = async (id: number) => {
    toast(translate('account.saved'));
    if (people.length === 0) await carryFasting(id);
    await load();
    setChosen(id);
    setVersion((now) => now + 1);
    if (welcome) setTab('medicines');
  };
  const remove = async () => {
    if (!person || !(await confirmDialog({ title: translate('account.delete'), body: translate('account.confirmDelete'), tone: 'danger' }))) return;
    await send(`/api/v1/me/profiles/${person.id}`, 'DELETE');
    setChosen(null);
    await load();
  };
  /** Another person's form opens in place of this one: what was typed and not saved would be lost. */
  const choose = async (next: number | 'new') => {
    if (next === chosen) return;
    if (dirty.current && !(await confirmDialog({ title: translate('account.leaveTitle'), body: translate('account.leaveBody'), action: translate('account.leaveAction') }))) return;
    setChosen(next);
    if (next === 'new') setTab('about');
  };
  const tabs: { value: Tab; label: string }[] = [
    { value: 'about', label: translate('account.about') },
    { value: 'medicines', label: translate('account.medicines') },
    { value: 'history', label: translate('account.history') },
  ];
  return (
    <main className="page grid gap-8">
      <PageHead icon={UserRound} color="var(--tone-iris)" title={welcome ? translate('account.welcome') : translate('account.title')} lead={welcome ? translate('account.welcomeLead') : `${me.email} · ${me.tier.name}`}>
        <div className="flex flex-wrap gap-2">
          {people.length > 0 && <Button onClick={() => navigate('/plan')}>{translate('account.finish')}</Button>}
          {!welcome && (
            <Button variant="outline" onClick={() => void leave(words.auth)}>
              <LogOut size={18} /> {translate('auth.signOut')}
            </Button>
          )}
        </div>
      </PageHead>
      {welcome && <WelcomeSteps step={people.length === 0 ? 0 : tab === 'medicines' ? 1 : tab === 'history' ? 2 : 0} />}
      <section className="grid gap-3">
        <h2 className="flex items-center gap-2 text-headline">
          <Users size={18} /> {translate('account.family')}
        </h2>
        <div className="flex flex-wrap gap-2">
          {people.map((row) => (
            <button key={row.id} type="button" aria-pressed={chosen === row.id} onClick={() => void choose(row.id)} className="chip press max-w-full gap-2 py-2 pl-2 pr-3.5">
              <span className="grid size-7 shrink-0 place-items-center rounded-full bg-primary-soft text-primary">
                <UserRound size={15} />
              </span>
              <span className="min-w-0 truncate">{row.name}</span> <span className="shrink-0 text-caption text-muted-foreground">{translate(`account.relation.${row.relation}`)}</span>
            </button>
          ))}
          <button type="button" aria-pressed={chosen === 'new'} onClick={() => void choose('new')} className="chip press gap-1.5">
            {full ? <Lock size={15} /> : <Plus size={15} />} {translate('account.addPerson')}
          </button>
        </div>
        {full && chosen === 'new' && <UpgradeCard text={translate('account.familyFull', { n: num(cap) })} />}
      </section>
      {(person || (chosen === 'new' && !full) || people.length === 0) && (
        <section className="surface grid grid-cols-[minmax(0,1fr)] gap-6 rounded-xl p-5 sm:p-7">
          {person && (
            <div className="min-w-0 max-w-full">
              <Segmented label={translate('account.profiles')} value={tab} onChange={(value) => { setTab(value); if (!welcome) remember(value); }} options={tabs} />
            </div>
          )}
          {/* stays in the page behind the other tabs, so a look at the medicines does not lose what was typed */}
          <div hidden={tab !== 'about' && person !== null}>
            <PersonForm key={`${person?.id ?? 'new'}-${version}`} boot={boot} me={me} person={chosen === 'new' && people.length > 0 ? null : seed} onSaved={(id) => void saved(id)} onDirty={onDirty} />
          </div>
          {person && tab === 'medicines' && (
            <>
              <h2 className="flex items-center gap-2 text-title-3 font-bold"><Pill size={20} /> {translate('meds.title')}</h2>
              <MedicinesPanel me={me} person={person} preset={wanted} onChanged={() => void load()} />
            </>
          )}
          {person && tab === 'history' && (
            <>
              <h2 className="flex items-center gap-2 text-title-3 font-bold"><ChartLine size={20} /> {translate('labs.title')}</h2>
              <BloodPressureCard me={me} person={person} onChanged={() => void load()} />
              <LabsPanel me={me} person={person} onChanged={() => void load()} />
            </>
          )}
          {person && tab === 'about' && person.relation !== 'me' && (
            <Button variant="ghost" onClick={() => void remove()} className="w-fit text-avoid-ink">
              {translate('account.delete')}
            </Button>
          )}
        </section>
      )}
      {!welcome && <Billing me={me} />}
    </main>
  );
}
