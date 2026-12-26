// A person's details in five parts (who, conditions, allergies, food, body). The save bar comes up as soon as something changes and stays
// in reach, so nobody has to scroll to the end of the form to keep a change.
import { useEffect, useState } from 'react';
import { AllergyPart, BodyPart, ConditionPart, FoodPart, WhoPart } from '@/components/account/PersonParts';
import { Button } from '@/components/ui/button';
import { ApiError, send } from '@/lib/api';
import { feature } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import { bodyOf, draftOf, sameDraft, type PersonDraft } from '@/lib/persondraft';
import type { Bootstrap, Me, Person } from '@/lib/types';

type Props = { boot: Bootstrap; me: Me; person: Person | null; onSaved: (id: number) => void; onDirty: (dirty: boolean) => void };

export function PersonForm({ boot, me, person, onSaved, onDirty }: Props) {
  const { translate, words } = useI18n();
  // id 0 is a draft (from the quick builder on Today): it is created, not updated
  const saved = person && person.id > 0 ? person : null;
  const [first] = useState(() => draftOf(person, me.name || translate('account.me')));
  const [draft, setDraft] = useState<PersonDraft>(first);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [busy, setBusy] = useState(false);
  const dirty = !sameDraft(first, draft);
  useEffect(() => {
    onDirty(dirty);
    return () => onDirty(false);
  }, [dirty, onDirty]);
  const set = (change: Partial<PersonDraft>) => setDraft((now) => ({ ...now, ...change }));
  const save = async () => {
    setBusy(true);
    setErrors({});
    try {
      const row = await send<{ id: number }>(saved ? `/api/v1/me/profiles/${saved.id}` : '/api/v1/me/profiles', saved ? 'PUT' : 'POST', bodyOf(draft));
      onSaved(row.id);
    } catch (error) {
      // the server names the field; the words come from the reader's language
      const fields = error instanceof ApiError ? Object.entries(error.fields).map(([field, said]) => [field, words.account.wrong[field] ?? said]) : [];
      setErrors(fields.length ? Object.fromEntries(fields) : { form: whyRefused(error, translate) });
    } finally {
      setBusy(false);
    }
  };
  const part = { draft, set, errors };
  const problem = errors.form ?? Object.values(errors)[0];
  return (
    <form
      noValidate
      onSubmit={(event) => {
        event.preventDefault();
        void save();
      }}
    >
      <WhoPart {...part} />
      <ConditionPart {...part} boot={boot} cap={feature(me, 'conditions')} />
      <AllergyPart {...part} boot={boot} />
      <FoodPart {...part} boot={boot} modesAllowed={feature(me, 'diet_modes') !== 0} />
      <BodyPart {...part} />
      {(dirty || !saved) && (
        <div className="save-bar glass glass-dense enter-pop">
          <p role="status" className={problem ? 'text-avoid-ink' : undefined}>{problem ?? (saved ? translate('account.unsaved') : translate('account.unsavedNew'))}</p>
          {saved && (
            <Button type="button" variant="ghost" size="sm" disabled={busy} onClick={() => { setDraft(first); setErrors({}); }}>
              {translate('account.undo')}
            </Button>
          )}
          <Button type="submit" size="sm" state={busy ? 'busy' : 'idle'}>{translate('account.save')}</Button>
        </div>
      )}
    </form>
  );
}
