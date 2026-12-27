// Admin: medical review of the notes that say how a way of eating fits a condition, a pregnancy, an age or a medicine. A draft is hidden
// from people (they read "ask your doctor" instead) until a medical reviewer marks it; the drafts come first. Both languages are shown,
// because both go live together.
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { ShieldKey, Stethoscope } from '@/components/icons/page';
import { SourceLink } from '@/components/mode/SourceLink';
import { Button } from '@/components/ui/button';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { ModeNoteAdmin } from '@/lib/types';

export function ModeNotes({ admin }: { admin: Admin }) {
  const { translate, lang, num } = useI18n();
  const { data, error, reload } = useGet<ModeNoteAdmin[]>('/api/v1/admin/mode-notes', admin.token);
  const [busy, setBusy] = useState('');
  const review = async (note: ModeNoteAdmin) => {
    setBusy(`${note.kind}:${note.id}`);
    try {
      await send(`/api/v1/admin/mode-notes/${note.kind}/${note.id}/review`, 'POST', undefined, admin.token);
      toast(translate('admin.ops.reviewed'));
      reload();
      admin.saved();
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    } finally {
      setBusy('');
    }
  };
  const waiting = data?.filter((note) => !note.reviewed_on).length ?? 0;
  return (
    <section className="surface grid gap-4 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Stethoscope} title={translate('admin.ops.modeNotes')} lead={translate('admin.ops.modeNotesLead')} accent="aubergine" className="mb-0" />
      {error && <p role="alert" className="text-footnote text-avoid-ink">{error}</p>}
      {data && <p className="text-footnote text-muted-foreground">{translate('admin.ops.unreviewed')}: {num(waiting)}</p>}
      <ul className="grid">
        {data?.map((note) => {
          const key = `${note.kind}:${note.id}`;
          return (
            <li key={key} className="grid gap-3 border-b py-4 last:border-0 md:grid-cols-[minmax(0,1fr)_auto] md:items-start">
              <div className="grid gap-1.5">
                <p className="flex flex-wrap items-center gap-2 text-subhead font-semibold">
                  {lang === 'bn' ? note.title_bn : note.title_en}
                  <span className="rounded-full border px-2 py-0.5 text-caption">{translate(`modes.stance.${note.stance}`)}</span>
                  <span className={`rounded-full border px-2 py-0.5 text-caption ${note.active ? 'text-ok-ink' : 'text-limit-ink'}`}>{note.active ? translate('admin.ops.live') : translate('admin.ops.draft')}</span>
                  <span className="text-footnote font-medium text-muted-foreground">{note.reviewed_on ?? translate('admin.ops.neverReviewed')}</span>
                </p>
                <p lang="bn" className="max-w-[70ch] text-subhead">{note.reason_bn}</p>
                <p lang="en" className="max-w-[70ch] text-subhead text-muted-foreground">{note.reason_en}</p>
                {note.source ? <SourceLink source={note.source} /> : <span className="text-caption font-semibold text-avoid-ink">{translate('admin.ops.uncited')}</span>}
              </div>
              {!note.reviewed_on && (
                <Button size="sm" variant="outline" icon={ShieldKey} title={translate('admin.ops.modeNotesHint')} state={busy === key ? 'busy' : 'idle'} disabled={!note.source} onClick={() => void review(note)}>
                  {translate('admin.ops.review')}
                </Button>
              )}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
