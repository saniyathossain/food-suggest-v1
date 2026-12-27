// "I ate this": the key beside a dish, for whoever keeps a meal log. Its sheet is fetched when it is asked for.
import { lazy, Suspense, useState } from 'react';
import { Utensils } from '@/components/icons';
import { Button } from '@/components/ui/button';
import { feature, useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import type { DishMealInput } from '@/lib/types';

const EatSheet = lazy(() => import('@/components/eat/EatSheet').then((module) => ({ default: module.EatSheet })));

/** A recipe of ours by its slug, or somebody's own dish by its name and parts. */
export type Eaten = Pick<DishMealInput, 'recipe' | 'name' | 'dish'>;

type Props = Readonly<{ title: string; eaten: Eaten; variant?: 'outline' | 'default' | 'ghost'; className?: string }>;

export function EatKey({ title, eaten, variant = 'outline', className }: Props) {
  const { translate } = useI18n();
  const { me } = useAuth();
  const [isOpen, setOpen] = useState(false);
  if (feature(me, 'meal_log') === 0) return null;
  return (
    <>
      <Button variant={variant} icon={Utensils} className={className} onClick={() => setOpen(true)}>{translate('eat.add')}</Button>
      {isOpen && <Suspense fallback={null}><EatSheet title={title} eaten={eaten} onClose={() => setOpen(false)} /></Suspense>}
    </>
  );
}
