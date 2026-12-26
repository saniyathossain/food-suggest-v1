// The place a person fasts in: a district of Bangladesh or a city of the world, searched on the server. A button finds the nearest one;
// it asks for the device's position only when pressed. "Not chosen" stays a choice.
import { useState } from 'react';
import { MapPin } from '@/components/icons/page';
import { RemoteSelect } from '@/components/kit/remoteselect';
import { Button } from '@/components/ui/button';
import { useI18n } from '@/lib/i18n';
import { canLocate, nearestPlace, type NearestFailure } from '@/lib/nearest';

type Props = Readonly<{ id: string; value: string; onChange: (code: string) => void; disabled?: boolean }>;

export function PlacePick({ id, value, onChange, disabled }: Props) {
  const { translate } = useI18n();
  const [isLooking, setIsLooking] = useState(false);
  const [failure, setFailure] = useState<NearestFailure | null>(null);
  const look = async () => {
    setIsLooking(true);
    setFailure(null);
    try {
      onChange(await nearestPlace());
    } catch (reason) {
      setFailure(reason === 'denied' ? 'denied' : 'unknown');
    } finally {
      setIsLooking(false);
    }
  };
  return (
    <div className="grid gap-2">
      <RemoteSelect id={id} kind="places" aria-label={translate('places.label')} value={value} onChange={onChange} emptyLabel={translate('fastTimes.notChosen')} disabled={disabled} />
      <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-1">
        {canLocate() && <Button variant="ghost" size="sm" className="-ml-4" icon={MapPin} state={isLooking ? 'busy' : 'idle'} disabled={disabled} onClick={() => void look()}>{translate('places.nearest')}</Button>}
        <a href="https://www.geonames.org" target="_blank" rel="noopener noreferrer" className="inline-block w-fit py-1 text-caption text-muted-foreground">{translate('places.credit')}</a>
      </div>
      {failure && <p role="alert" className="text-footnote">{translate(`places.${failure}`)}</p>}
    </div>
  );
}
