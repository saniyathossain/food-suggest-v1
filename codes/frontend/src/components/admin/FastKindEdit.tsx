// Admin: one kind of fast in both languages, the days it falls on, and what each school of law says about it. A school's note is shown to
// people only with the name of the scholar who read it; the server refuses it otherwise.
import { useState, type ReactNode } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input, Textarea } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Segmented } from '@/components/ui/segmented';
import { Select } from '@/components/ui/select';
import { Switch } from '@/components/ui/switch';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { FastKindAdmin, FastNoteAdmin, FastStance, Madhab } from '@/lib/types';

const STANCES: FastStance[] = ['sunnah', 'forbidden', 'obligatory'];
const MADHABS: Madhab[] = ['hanafi', 'shafii', 'maliki', 'hanbali'];
const numberOf = (text: string): number | null => (text.trim() === '' ? null : Number(text));

function Field({ id, label, children }: { id: string; label: string; children: ReactNode }) {
  return (
    <div className="grid content-end gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      {children}
    </div>
  );
}

type Edit = { row: FastKindAdmin; change: (patch: Partial<FastKindAdmin>) => void };

function Days({ row, change }: Edit) {
  const { t, lang } = useI18n();
  const words = t.admin.fastYear;
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  if (row.kind === 'weekly') {
    return (
      <Field id="fast-weekday" label={words.weekday}>
        <Select id="fast-weekday" aria-label={words.weekday} as="menu" value={String(row.weekday ?? 1)} onChange={(event) => change({ weekday: Number(event.target.value) })}>
          {Array.from({ length: 7 }, (_, day) => <option key={day} value={String(day)}>{new Date(2023, 0, 1 + day).toLocaleDateString(locale, { weekday: 'long' })}</option>)}
        </Select>
      </Field>
    );
  }
  return (
    <div className="grid gap-4 sm:grid-cols-2">
      <Field id="fast-month" label={words.month}>
        <Select id="fast-month" aria-label={words.month} as="menu" searchable value={String(row.month ?? '')} onChange={(event) => change({ month: numberOf(event.target.value) })}>
          <option value="">{words.everyMonth}</option>
          {t.fastYear.months.map((name, index) => <option key={name} value={String(index + 1)}>{name}</option>)}
        </Select>
      </Field>
      {(['first', 'last', 'pick'] as const).map((key) => (
        <Field key={key} id={`fast-${key}`} label={words[key]}>
          <Input id={`fast-${key}`} type="number" min={1} max={30} value={row[key] ?? ''} onChange={(event) => change({ [key]: numberOf(event.target.value) })} />
        </Field>
      ))}
    </div>
  );
}

function Words({ row, change }: Edit) {
  const { t } = useI18n();
  const words = t.admin.fastYear;
  return (
    <div className="grid gap-4 sm:grid-cols-2">
      <Field id="fast-name-bn" label={words.nameBn}><Input id="fast-name-bn" value={row.name.bn} onChange={(event) => change({ name: { ...row.name, bn: event.target.value } })} /></Field>
      <Field id="fast-name-en" label={words.nameEn}><Input id="fast-name-en" value={row.name.en} onChange={(event) => change({ name: { ...row.name, en: event.target.value } })} /></Field>
      <Field id="fast-reason-bn" label={t.admin.ops.reasonBn}><Textarea id="fast-reason-bn" rows={3} value={row.reason.bn} onChange={(event) => change({ reason: { ...row.reason, bn: event.target.value } })} /></Field>
      <Field id="fast-reason-en" label={t.admin.ops.reasonEn}><Textarea id="fast-reason-en" rows={3} value={row.reason.en} onChange={(event) => change({ reason: { ...row.reason, en: event.target.value } })} /></Field>
      <Field id="fast-source" label={t.admin.ops.sourceKey}><Input id="fast-source" value={row.source_key ?? ''} onChange={(event) => change({ source_key: event.target.value || null })} /></Field>
      <Field id="fast-sort" label={words.sort}><Input id="fast-sort" type="number" value={row.sort} onChange={(event) => change({ sort: Number(event.target.value) })} /></Field>
    </div>
  );
}

function SchoolNotes({ admin, row, path, onSaved }: { admin: Admin; row: FastKindAdmin; path: string; onSaved: () => void }) {
  const { t } = useI18n();
  const words = t.admin.fastYear;
  const [madhab, setMadhab] = useState<Madhab>('hanafi');
  const [drafts, setDrafts] = useState<FastNoteAdmin[]>(row.notes);
  const draft = drafts.find((item) => item.madhab === madhab) ?? { madhab, note: { en: '', bn: '' }, active: false, reviewed_by: null };
  const change = (patch: Partial<FastNoteAdmin>) => setDrafts([...drafts.filter((item) => item.madhab !== madhab), { ...draft, ...patch }]);
  const save = async () => {
    try {
      await send(`${path}/${row.slug}/notes/${madhab}`, 'PUT', draft, admin.token);
      toast(t.admin.saved);
      onSaved();
    } catch (failure) {
      toast(refusalText(failure));
    }
  };
  return (
    <section className="grid gap-4 border-t pt-5">
      <div className="grid gap-1">
        <h3 className="text-headline">{words.notesTitle}</h3>
        <p className="text-subhead text-muted-foreground">{words.notesLead}</p>
      </div>
      <Segmented label={words.notesTitle} value={madhab} onChange={setMadhab} size="sm" className="w-fit" options={MADHABS.map((value) => ({ value, label: t.fastYear.madhabs[value] }))} />
      <div className="grid gap-4 sm:grid-cols-2">
        <Field id="fast-note-bn" label={words.noteBn}><Textarea id="fast-note-bn" rows={3} value={draft.note.bn} onChange={(event) => change({ note: { ...draft.note, bn: event.target.value } })} /></Field>
        <Field id="fast-note-en" label={words.noteEn}><Textarea id="fast-note-en" rows={3} value={draft.note.en} onChange={(event) => change({ note: { ...draft.note, en: event.target.value } })} /></Field>
        <Field id="fast-scholar" label={words.scholar}><Input id="fast-scholar" value={draft.reviewed_by ?? ''} onChange={(event) => change({ reviewed_by: event.target.value || null })} /></Field>
        <label className="flex items-center gap-3 self-end pb-2 text-subhead"><Switch checked={draft.active} onCheckedChange={(active) => change({ active })} /> {words.isShown}</label>
      </div>
      <Button variant="outline" className="w-fit" onClick={() => void save()}>{words.saveNote}</Button>
    </section>
  );
}

type Props = Readonly<{ admin: Admin; row: FastKindAdmin; path: string; onClose: () => void; onSaved: () => void }>;

export function FastKindEdit({ admin, row: saved, path, onClose, onSaved }: Props) {
  const { t, lang } = useI18n();
  const words = t.admin.fastYear;
  const isNew = saved.slug === '';
  const [row, setRow] = useState(saved);
  const [busy, setBusy] = useState(false);
  const change = (patch: Partial<FastKindAdmin>) => setRow((now) => ({ ...now, ...patch }));
  const save = async () => {
    setBusy(true);
    try {
      await send(`${path}/${encodeURIComponent(row.slug)}`, 'PUT', row, admin.token);
      toast(t.admin.saved);
      onSaved();
      onClose();
    } catch (failure) {
      toast(refusalText(failure));
    } finally {
      setBusy(false);
    }
  };
  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent className="max-w-2xl">
        <DialogHeader>
          <DialogTitle>{isNew ? words.add : words.editTitle}</DialogTitle>
          <DialogDescription>{isNew ? words.kindsLead : saved.name[lang]}</DialogDescription>
        </DialogHeader>
        <div className="grid gap-5">
          {isNew && <Field id="fast-slug" label={words.slug}><Input id="fast-slug" value={row.slug} onChange={(event) => change({ slug: event.target.value })} /></Field>}
          <div className="flex flex-wrap items-center gap-4">
            <Segmented label={t.admin.kind} value={row.stance} onChange={(stance) => change({ stance })} options={STANCES.map((value) => ({ value, label: words.stance[value] }))} />
            <Segmented label={words.falls} value={row.kind} onChange={(kind) => change({ kind })} options={(['weekly', 'lunar'] as const).map((value) => ({ value, label: words.kind[value] }))} />
            <label className="flex items-center gap-3 text-subhead"><Switch checked={row.active} onCheckedChange={(active) => change({ active })} /> {words.isShown}</label>
          </div>
          <Days row={row} change={change} />
          <Words row={row} change={change} />
          {!isNew && <SchoolNotes admin={admin} row={saved} path={path} onSaved={onSaved} />}
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={onClose}>{t.ask.cancel}</Button>
          <Button state={busy ? 'busy' : 'idle'} disabled={row.slug === ''} onClick={() => void save()}>{t.admin.save}</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
