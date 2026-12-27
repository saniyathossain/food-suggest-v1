// The outage card (Shell Console's outage page, Pathya's look), told over everything when the server or its database is down, or
// this device is offline: what is wrong, that nothing is lost, a live row per thing it waits for (kit StatusRow), a round counter running down to the next check
// (kit RoundCounter; the pause doubles each time, 2 s → 60 s), how long it has lasted (kit Elapsed), and an automatic reload the
// moment /readyz answers. Its own chunk, fetched when the browser is idle after the first page (App.tsx), so it is here before it
// is needed; components/Outage.tsx has a plain fallback for the rare outage that comes first.
import { RotateCw, type AppIcon } from '@/components/icons';
import { Copy, Database, Globe, HardDrive, Repeat, Server, Timer, WifiOff, Zap } from '@/components/icons/page';
import { useOutageChecks } from '@/components/useOutageChecks';
import { RoundCounter } from '@/components/kit/countdown';
import { Elapsed } from '@/components/kit/elapsed';
import { Rolling } from '@/components/kit/rolling';
import { StatusRow, type CheckState } from '@/components/kit/statusrow';
import { ActionButton } from '@/components/ui/action-button';
import { Button } from '@/components/ui/button';
import { toast } from '@/components/kit/toast';
import { useI18n } from '@/lib/i18n';
import type { Outage } from '@/lib/outage';

const KIND_ICON: Record<string, AppIcon> = { database: Database, cache: Zap, storage: HardDrive };

const stateOf = (up: boolean, checking: boolean): CheckState => {
  if (up) return 'ok';
  return checking ? 'checking' : 'bad';
};

function Card({ outage }: { outage: Outage }) {
  const { translate, words, num } = useI18n();
  const { checks, kind, state, tries, wait, check } = useOutageChecks(outage);
  const checking = state === 'checking';
  const offline = kind === 'offline';
  const serverUp = checks.length > 0;
  const LeadIcon = offline ? WifiOff : kind === 'database' ? Database : Server;
  const details = [`Pathya outage · ${kind}`, new Date(outage.since).toISOString(), location.href, outage.requestId && `request ${outage.requestId}`].filter(Boolean).join('\n');
  const copy = () =>
    navigator.clipboard.writeText(details).then(() => toast(translate('outage.copied')));
  return (
    <main role="alert" className="surface outage-card shadow-lg">
      <RoundCounter state={state} until={wait.until} total={wait.total} label={translate('outage.nextCheck')} checking={translate('outage.checking')} icon={<LeadIcon size={22} />} format={num} />
      <div className="grid gap-1.5">
        <h1 className="text-title-2 text-balance">{state === 'done' ? translate('outage.back') : translate(`outage.${kind}.title`)}</h1>
        <p className="text-subhead text-pretty text-muted-foreground">{state === 'done' ? translate('outage.safe') : translate(`outage.${kind}.why`)}</p>
      </div>
      <dl className="outage-facts">
        <div>
          <Timer size={16} />
          <dt>{translate('outage.downFor')}</dt>
          <dd><Elapsed since={outage.since} /></dd>
        </div>
        <div>
          <Repeat size={16} />
          <dt>{translate('outage.checks')}</dt>
          <dd><Rolling text={num(tries)} forward /></dd>
        </div>
      </dl>
      <ul className="well w-full divide-y overflow-hidden text-start">
        <StatusRow icon={Globe} label={translate('outage.you')} state={stateOf(!offline, checking)} note={offline ? translate('outage.notAnswering') : translate('outage.answering')} />
        <StatusRow icon={Server} label={translate('outage.serverRow')} state={stateOf(serverUp, checking)} note={serverUp ? translate('outage.answering') : translate('outage.notAnswering')} />
        {checks.map((item) => (
          <StatusRow
            key={item.kind}
            icon={KIND_ICON[item.kind] ?? Server}
            label={`${words.outage.kinds[item.kind as keyof typeof words.outage.kinds] ?? item.kind} · ${item.name}`}
            state={stateOf(item.up, checking)}
            note={item.up ? translate('outage.answering') : item.critical ? translate('outage.needed') : translate('outage.optional')}
          />
        ))}
      </ul>
      <div className="flex flex-wrap justify-center gap-2">
        <ActionButton icon={RotateCw} onClick={check}>
          {translate('outage.checkNow')}
        </ActionButton>
        <Button variant="outline" icon={Copy} onClick={() => void copy().catch(() => undefined)}>
          {translate('outage.copy')}
        </Button>
      </div>
      {state !== 'done' && <p className="text-footnote text-muted-foreground">{translate('outage.safe')}</p>}
    </main>
  );
}

export default Card;
