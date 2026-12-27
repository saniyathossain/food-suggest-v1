// Who ate how much of a dish, at which meal and on which day. The server counts what it brought (POST …/meals/dishes); the same sheet sent
// twice after a lost answer is one meal.
import { useState, type ReactNode } from 'react';
import type { Eaten } from '@/components/eat/EatKey';
import { DatePicker } from '@/components/kit/datepicker';
import { toast } from '@/components/kit/toast';
import { today } from '@/components/planner/portion';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Select } from '@/components/ui/select';
import { endpoints, send, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { mealOfHour, MEALS, shareInWords, SHARES } from '@/lib/meals';
import { whyRefused } from '@/lib/refusal';
import type { DishMealInput, MealTime, Person } from '@/lib/types';

function Row({ label, children }: Readonly<{ label: string; children: ReactNode }>) {
  return (
    <div className="grid gap-1.5">
      <span aria-hidden className="text-subhead font-semibold">{label}</span>
      {children}
    </div>
  );
}

export function EatSheet({ title, eaten, onClose }: Readonly<{ title: string; eaten: Eaten; onClose: () => void }>) {
  const { translate, lang } = useI18n();
  const { data: people } = useResource<Person[]>(endpoints.people(lang));
  const [picked, setPicked] = useState<number | null>(null);
  const [meal, setMeal] = useState<MealTime>(() => mealOfHour(new Date().getHours()));
  const [share, setShare] = useState<number>(1);
  const [day, setDay] = useState(today());
  const [once] = useState(() => crypto.randomUUID?.() ?? `eaten-${Date.now()}`);
  const [refusal, setRefusal] = useState('');
  const [isBusy, setBusy] = useState(false);
  const person = picked ?? people?.[0]?.id ?? null;
  const onSave = async () => {
    if (person === null) return;
    setBusy(true);
    setRefusal('');
    try {
      await send(endpoints.dishMeals(person), 'POST', { ...eaten, eaten: share, eaten_on: day, meal } satisfies DishMealInput, undefined, once);
      toast(translate('eat.done', { meal: translate(`planner.meals.${meal}`) }));
      onClose();
    } catch (error) {
      setRefusal(whyRefused(error, translate));
      setBusy(false);
    }
  };
  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{translate('eat.add')}</DialogTitle>
          <DialogDescription>{title}</DialogDescription>
        </DialogHeader>
        {people && people.length > 1 && (
          <Row label={translate('eat.who')}>
            <Select value={String(person ?? '')} onChange={(event) => setPicked(Number(event.target.value))} aria-label={translate('eat.who')}>
              {people.map((item) => <option key={item.id} value={String(item.id)}>{item.name}</option>)}
            </Select>
          </Row>
        )}
        <Row label={translate('eat.share')}>
          <Select value={String(share)} onChange={(event) => setShare(Number(event.target.value))} aria-label={translate('eat.share')}>
            {SHARES.map((item) => <option key={item} value={String(item)}>{shareInWords(item, translate)}</option>)}
          </Select>
        </Row>
        <div className="grid gap-4 sm:grid-cols-2">
          <Row label={translate('eat.meal')}>
            <Select value={meal} onChange={(event) => setMeal(event.target.value as MealTime)} aria-label={translate('eat.meal')}>
              {MEALS.map((item) => <option key={item} value={item}>{translate(`planner.meals.${item}`)}</option>)}
            </Select>
          </Row>
          <Row label={translate('eat.day')}><DatePicker value={day} max={today()} onChange={setDay} label={translate('eat.day')} /></Row>
        </div>
        <p className="text-footnote text-muted-foreground">{translate(eaten.recipe ? 'eat.note' : 'eat.noteOwn')}</p>
        {people?.length === 0 && <p role="alert" className="text-subhead text-limit-ink">{translate('planner.noProfile')}</p>}
        {refusal && <p role="alert" className="text-subhead text-avoid-ink">{refusal}</p>}
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>{translate('ask.cancel')}</Button>
          <Button state={isBusy ? 'busy' : 'idle'} disabled={person === null || !day} onClick={() => void onSave()}>{translate('eat.save')}</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
