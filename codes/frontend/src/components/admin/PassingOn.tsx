// Admin: whether the counts are also passed on to another service, how that goes, and a test of it. The service and its secret are set on the
// server only (ANALYTICS_DRIVER); nothing here can show or change them.
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { Check, CircleAlert, ExternalLink } from '@/components/icons/page';
import { SectionTitle } from '@/components/kit/section';
import { Button } from '@/components/ui/button';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { PassingOn as State, PassingOnTest } from '@/lib/types';

export function PassingOn({ admin, state }: Readonly<{ admin: Admin; state: State }>) {
  const { translate, num } = useI18n();
  const [answer, setAnswer] = useState<PassingOnTest | null>(null);
  const [isBusy, setIsBusy] = useState(false);
  const onTest = async () => {
    setIsBusy(true);
    try {
      setAnswer(await send<PassingOnTest>('/api/v1/admin/app/passing-on/test', 'POST', undefined, admin.token));
    } catch (failure) {
      setAnswer({ is_good: false, answer: refusalText(failure) });
    } finally {
      setIsBusy(false);
    }
  };
  return (
    <section className="surface grid gap-4 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={ExternalLink} title={translate('admin.passingOn.title')} lead={translate('admin.passingOn.lead')} accent="aubergine" className="mb-0" />
      <p className="text-subhead">{state.is_on ? translate('admin.passingOn.on', { driver: translate(`admin.passingOn.drivers.${state.driver as 'ga4' | 'http'}`) }) : translate('admin.passingOn.off')}</p>
      {state.is_on && (
        <>
          <dl className="flex flex-wrap gap-x-6 gap-y-1 text-subhead">
            {(['sent', 'failed', 'dropped'] as const).map((key) => (
              <div key={key} className="flex items-baseline gap-2">
                <dt className="text-muted-foreground">{translate(`admin.passingOn.${key}`)}</dt>
                <dd className="font-semibold tabular-nums">{num(Number(state[key]))}</dd>
              </div>
            ))}
          </dl>
          <Button variant="outline" className="w-fit" state={isBusy ? 'busy' : 'idle'} onClick={() => void onTest()}>{translate('admin.passingOn.test')}</Button>
        </>
      )}
      {answer && (
        <p role="status" className="flex items-start gap-2 text-subhead">
          {answer.is_good ? <Check size={17} className="mt-0.5 shrink-0 text-recommended-ink" /> : <CircleAlert size={17} className="mt-0.5 shrink-0 text-avoid-ink" />}
          <span className="min-w-0 break-words">{answer.answer || translate(answer.is_good ? 'admin.passingOn.good' : 'admin.passingOn.bad')}</span>
        </p>
      )}
    </section>
  );
}
