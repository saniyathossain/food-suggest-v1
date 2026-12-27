// Admin: how suhoor and iftar are worked out abroad. The methods with their angle and minutes of care, and which method and whose lunar
// months each country goes by.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Globe } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { RemoteSelect } from '@/components/kit/remoteselect';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Segmented } from '@/components/ui/segmented';
import { Select } from '@/components/ui/select';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { CountryTimes, TimeMethodAdmin, TimeMethodInput } from '@/lib/types';

const METHODS = '/api/v1/admin/fasting/methods';
const COUNTRIES = '/api/v1/admin/fasting/countries';
const NUMBERS = ['fajr_angle', 'sehri_care', 'fajr_care', 'iftar_care'] as const;

/** Saves, says how it went, and tells whether it worked. */
function useSave(admin: Admin, onSaved: () => void) {
  const { translate } = useI18n();
  const [busy, setBusy] = useState(false);
  const save = async (path: string, body: unknown) => {
    setBusy(true);
    try {
      await send(path, 'PUT', body, admin.token);
      toast(translate('admin.saved'));
      onSaved();
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    } finally {
      setBusy(false);
    }
  };
  return { busy, save };
}

function MethodForm({ admin, method, onSaved }: { admin: Admin; method: TimeMethodAdmin; onSaved: () => void }) {
  const { translate } = useI18n();
  const [draft, setDraft] = useState({ en: method.name.en, bn: method.name.bn, fajr_angle: String(method.fajr_angle), sehri_care: String(method.sehri_care), fajr_care: String(method.fajr_care), iftar_care: String(method.iftar_care) });
  const { busy, save } = useSave(admin, onSaved);
  const body: TimeMethodInput = { name: { en: draft.en, bn: draft.bn }, fajr_angle: Number(draft.fajr_angle), sehri_care: Number(draft.sehri_care), fajr_care: Number(draft.fajr_care), iftar_care: Number(draft.iftar_care) };
  const isComplete = NUMBERS.every((key) => draft[key].trim() !== '' && Number.isFinite(Number(draft[key])));
  return (
    <div className="grid gap-4">
      <div className="grid gap-4 sm:grid-cols-2">
        {(['en', 'bn'] as const).map((lang) => (
          <div key={lang} className="grid gap-1.5">
            <Label htmlFor={`method-name-${lang}`}>{lang === 'en' ? translate('admin.times.nameEn') : translate('admin.times.nameBn')}</Label>
            <Input id={`method-name-${lang}`} value={draft[lang]} onChange={(event) => setDraft({ ...draft, [lang]: event.target.value })} />
          </div>
        ))}
      </div>
      <div className="grid grid-cols-2 items-end gap-4 lg:grid-cols-4">
        {NUMBERS.map((key) => (
          <div key={key} className="grid gap-1.5">
            <Label htmlFor={`method-${key}`}>{translate(`admin.times.${key}`)}</Label>
            <Input id={`method-${key}`} type="number" inputMode="decimal" step={key === 'fajr_angle' ? 0.1 : 1} min={key === 'fajr_angle' ? 10 : 0} max={key === 'fajr_angle' ? 20 : 15} value={draft[key]} onChange={(event) => setDraft({ ...draft, [key]: event.target.value })} />
          </div>
        ))}
      </div>
      <Button className="w-fit" state={busy ? 'busy' : 'idle'} disabled={!isComplete} onClick={() => void save(`${METHODS}/${method.slug}`, body)}>{translate('admin.times.saveMethod')}</Button>
    </div>
  );
}

function CountryForm({ admin, country, methods, onSaved }: { admin: Admin; country: CountryTimes; methods: TimeMethodAdmin[]; onSaved: () => void }) {
  const { translate, lang } = useI18n();
  const [method, setMethod] = useState(country.method ?? '');
  const [moon, setMoon] = useState(country.moon);
  const { busy, save } = useSave(admin, onSaved);
  const offered = methods.filter((item) => item.only_in === null || item.only_in === country.code);
  return (
    <>
      <div className="grid gap-1.5">
        <Label htmlFor="country-method">{translate('admin.times.method')}</Label>
        <Select id="country-method" aria-label={translate('admin.times.method')} value={method} onChange={(event) => setMethod(event.target.value)} as="menu" searchable>
          {offered.map((item) => <option key={item.slug} value={item.slug}>{item.name[lang]}</option>)}
        </Select>
      </div>
      <div className="grid gap-1.5">
        <p className="text-[13px] font-medium leading-none">{translate('admin.times.moon')}</p>
        <Segmented label={translate('admin.times.moon')} value={moon} onChange={setMoon} options={[{ value: 'SA', label: translate('admin.times.moons.SA') }, { value: 'BD', label: translate('admin.times.moons.BD') }]} />
      </div>
      <Button className="w-fit" state={busy ? 'busy' : 'idle'} disabled={method === country.method && moon === country.moon} onClick={() => void save(`${COUNTRIES}/${country.code}`, { method, moon })}>{translate('admin.save')}</Button>
    </>
  );
}

export function TimeMethods({ admin }: { admin: Admin }) {
  const { translate, lang, num } = useI18n();
  const methods = useGet<TimeMethodAdmin[]>(METHODS, admin.token);
  const countries = useGet<CountryTimes[]>(COUNTRIES, admin.token);
  const [slug, setSlug] = useState('');
  const [code, setCode] = useState('SA');
  const method = methods.data?.find((item) => item.slug === slug) ?? methods.data?.[0];
  const country = countries.data?.find((item) => item.code === code);
  const reload = () => {
    methods.reload();
    countries.reload();
  };
  const error = methods.error ?? countries.error;
  return (
    <section className="surface grid gap-6 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Globe} title={translate('admin.times.title')} lead={translate('admin.times.lead')} accent="aubergine" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!error && (!methods.data || !countries.data) && <RowsShape rows={3} className="min-h-40" />}
      {methods.data && method && country && (
        <>
          <div className="grid items-end gap-4 lg:grid-cols-[minmax(0,16rem)_minmax(0,20rem)_auto_auto] lg:justify-start">
            <div className="grid gap-1.5">
              <Label htmlFor="times-country">{translate('admin.times.country')}</Label>
              <RemoteSelect id="times-country" kind="countries" aria-label={translate('admin.times.country')} value={code} token={admin.token} onChange={setCode} />
            </div>
            <CountryForm key={`${country.code}-${country.method}-${country.moon}`} admin={admin} country={country} methods={methods.data} onSaved={reload} />
          </div>
          <div className="grid gap-4 border-t pt-6">
            <div className="grid max-w-md gap-1.5">
              <Label htmlFor="times-method">{translate('admin.times.edit')}</Label>
              <Select id="times-method" aria-label={translate('admin.times.edit')} value={method.slug} onChange={(event) => setSlug(event.target.value)} as="menu" searchable>
                {methods.data.map((item) => <option key={item.slug} value={item.slug}>{`${item.name[lang]}: ${translate('admin.times.used', { n: num(item.countries) })}`}</option>)}
              </Select>
            </div>
            <MethodForm key={`${method.slug}-${JSON.stringify(method)}`} admin={admin} method={method} onSaved={reload} />
          </div>
        </>
      )}
    </section>
  );
}
