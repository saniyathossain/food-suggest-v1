// Sign in, create an account, forgot password, reset password: one calm card each. Field errors come from the API, under
// their field. After signing in you return to the page that sent you here (or your plan / the welcome steps).
import { useState, type FormEvent, type ReactNode } from 'react';
import { KeyRound } from '@/components/icons';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ApiError, send } from '@/lib/api';
import { nextPath, signIn, signUp } from '@/lib/auth';
import { carryFasting } from '@/lib/guestfasts';
import { readPrefs } from '@/lib/prefs';
import { useI18n, type Translate } from '@/lib/i18n';
import { navigate, onLink } from '@/lib/router';

const LOOKS_LIKE_EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const LEAST_PASSWORD = 8;

type Answers = { name: string; email: string; password: string };

/** What is missing, said before anything is sent. */
function wrongWith(mode: AuthMode, { name, email, password }: Answers, translate: Translate): Record<string, string> {
  const wrong: Record<string, string> = {};
  if (mode === 'register' && !name.trim()) wrong.name = translate('auth.nameNeeded');
  if (mode !== 'reset' && !LOOKS_LIKE_EMAIL.test(email.trim())) wrong.email = translate('auth.emailNeeded');
  if (mode === 'login' && !password) wrong.password = translate('auth.passwordNeeded');
  if ((mode === 'register' || mode === 'reset') && password.length < LEAST_PASSWORD) wrong.password = translate('auth.passwordShort');
  return wrong;
}

/** The server's refusal in the reader's language: a field it names after the first check can only mean one thing on each page. */
function refusalOf(mode: AuthMode, error: unknown, translate: Translate): Record<string, string> {
  if (!(error instanceof ApiError)) return { email: translate('auth.failed') };
  if (error.status === 429) return { email: translate('auth.tooMany') };
  if (error.status === 503 && mode === 'forgot') return { email: translate('auth.forgotOff') };
  if (error.fields.email) return { email: mode === 'login' ? translate('auth.wrong') : mode === 'register' ? translate('auth.taken') : translate('auth.emailNeeded') };
  return Object.keys(error.fields).length > 0 ? error.fields : { email: translate('auth.failed') };
}

export type AuthMode = 'login' | 'register' | 'forgot' | 'reset';

function Field({ id, label, hint, error, children }: { id: string; label: string; hint?: string | undefined; error?: string | undefined; children: ReactNode }) {
  return (
    <div className="grid gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      {children}
      {error ? (
        <p role="alert" className="text-footnote text-avoid-ink">
          {error}
        </p>
      ) : (
        hint && <p className="text-footnote text-muted-foreground">{hint}</p>
      )}
    </div>
  );
}

/** `canMail`: whether this server can send the reset link; when it cannot, the page says so instead of asking for an email. */
export default function Auth({ mode, canMail = true }: { mode: AuthMode; canMail?: boolean }) {
  const { translate, lang } = useI18n();
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const titles: Record<AuthMode, [string, string]> = {
    login: [translate('auth.signIn'), translate('auth.signInLead')],
    register: [translate('auth.signUp'), translate('auth.signUpLead')],
    forgot: [translate('auth.forgotTitle'), canMail ? translate('auth.forgotLead') : ''],
    reset: [translate('auth.resetTitle'), ''],
  };
  const submit = async (event: FormEvent) => {
    event.preventDefault();
    const wrong = wrongWith(mode, { name, email, password }, translate);
    setErrors(wrong);
    const [first] = Object.keys(wrong);
    if (first) {
      document.getElementById(first)?.focus();
      return;
    }
    setBusy(true);
    try {
      if (mode === 'login') {
        await signIn(email, password);
        navigate(nextPath());
      } else if (mode === 'register') {
        const me = await signUp(name, email, password, lang);
        // choices made in the builder before signing up become the first profile, so the full plan is ready at once
        const draft = readPrefs().profile;
        if (draft) {
          const body = {
            name: me.name,
            relation: 'me',
            birth_year: new Date().getFullYear() - draft.age,
            gender: draft.gender,
            country: draft.country,
            pregnancy: 'none',
            mode: draft.mode ?? 'everyday',
            allergies: [],
            surgeries: [],
            conditions: draft.conditions.map((slug) => ({ slug })),
            ...(draft.place ? { place: draft.place } : {}),
          };
          const saved = await send<{ id: number }>('/api/v1/me/profiles', 'POST', body).catch(() => null);
          if (saved) await carryFasting(saved.id);
          navigate(saved ? nextPath('/plan') : '/welcome');
        } else {
          navigate('/welcome');
        }
      } else if (mode === 'forgot') {
        await send('/api/v1/auth/forgot', 'POST', { email });
        setDone(true);
      } else {
        await send('/api/v1/auth/reset', 'POST', { token: new URLSearchParams(location.search).get('token') ?? '', password });
        setDone(true);
      }
    } catch (error) {
      setErrors(refusalOf(mode, error, translate));
    } finally {
      setBusy(false);
    }
  };
  const [title, lead] = titles[mode];
  return (
    <main className="page grid min-h-[72dvh] place-items-center">
      <form onSubmit={(event) => void submit(event)} className="surface grid w-full max-w-md gap-5 rounded-xl p-6 sm:p-8" noValidate>
        <span className="tone-soft grid size-14 place-items-center rounded-2xl [--tone:var(--brand)]">
          <KeyRound size={26} />
        </span>
        <div>
          <h1 className="text-title-1 font-bold">{title}</h1>
          {lead && <p className="mt-1 text-subhead text-muted-foreground">{lead}</p>}
        </div>
        {mode === 'forgot' && !canMail ? (
          <p className="rounded-xl bg-muted p-4 text-subhead">{translate('auth.forgotOff')}</p>
        ) : done ? (
          <p role="status" className="rounded-xl bg-primary-soft p-4 text-subhead">
            {mode === 'forgot' ? translate('auth.forgotSent') : translate('auth.resetDone')}
          </p>
        ) : (
          <>
            {mode === 'register' && (
              <Field id="name" label={translate('auth.name')} error={errors.name}>
                <Input id="name" placeholder={translate('ph.name')} autoComplete="name" value={name} onChange={(event) => setName(event.target.value)} aria-invalid={Boolean(errors.name) || undefined} />
              </Field>
            )}
            {mode !== 'reset' && (
              <Field id="email" label={translate('auth.email')} error={errors.email}>
                <Input id="email" placeholder={translate('ph.email')} type="email" autoComplete="email" inputMode="email" value={email} onChange={(event) => setEmail(event.target.value)} aria-invalid={Boolean(errors.email) || undefined} />
              </Field>
            )}
            {mode !== 'forgot' && (
              <Field id="password" label={translate('auth.password')} hint={mode === 'login' ? undefined : translate('auth.passwordHint')} error={errors.password ?? errors.token}>
                <Input id="password" placeholder={mode === 'login' ? translate('ph.password') : translate('ph.newPassword')} type="password" autoComplete={mode === 'login' ? 'current-password' : 'new-password'} value={password} onChange={(event) => setPassword(event.target.value)} aria-invalid={Boolean(errors.password) || undefined} />
              </Field>
            )}
            <Button type="submit" state={busy ? 'busy' : 'idle'} className="w-full justify-center">
              {mode === 'login' ? translate('auth.signIn') : mode === 'register' ? translate('auth.signUp') : mode === 'forgot' ? translate('auth.send') : translate('auth.save')}
            </Button>
          </>
        )}
        <div className="grid gap-1.5 text-subhead text-muted-foreground">
          {mode === 'login' && (
            <>
              <a href="/forgot" onClick={onLink} className="w-fit py-1 font-semibold text-primary">
                {translate('auth.forgot')}
              </a>
              <p>
                {translate('auth.noAccount')}{' '}
                <a href={`/register${location.search}`} onClick={onLink} className="inline-block py-1 font-semibold text-primary">
                  {translate('auth.signUp')}
                </a>
              </p>
            </>
          )}
          {mode !== 'login' && (
            <p>
              {translate('auth.haveAccount')}{' '}
              <a href="/login" onClick={onLink} className="inline-block py-1 font-semibold text-primary">
                {translate('auth.signIn')}
              </a>
            </p>
          )}
        </div>
      </form>
    </main>
  );
}
