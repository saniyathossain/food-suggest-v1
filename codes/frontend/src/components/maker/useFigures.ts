// What the open dish comes to, counted by the server. It is asked when the hand rests; the last answer stays on show meanwhile, and an
// answer that was overtaken by a newer question is dropped.
import { useEffect, useState } from 'react';
import { endpoints, send } from '@/lib/api';
import type { Dish } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import { note } from '@/lib/note';
import type { DishAsk, DishFigures } from '@/lib/types';

const REST_MS = 220;
/** Dishes this visit already noted (lib/note): one dish is one count however often its weights change. */
const noted = new Set<string>();

function noteOnce(id: string): void {
  if (noted.has(id)) return;
  noted.add(id);
  note({ name: 'dish_counted' });
}

type Counted = { of: string; figures: DishFigures | null; failed: boolean };

export function useFigures({ id, servings, parts }: Dish): { figures: DishFigures | null; failed: boolean; again: () => void } {
  const { lang } = useI18n();
  const [turn, setTurn] = useState(0);
  const [counted, setCounted] = useState<Counted>({ of: id, figures: null, failed: false });
  const isEmpty = parts.length === 0;
  const asked = JSON.stringify({ servings, parts } satisfies DishAsk);
  useEffect(() => {
    if (isEmpty) return setCounted({ of: id, figures: null, failed: false });
    let live = true;
    const timer = window.setTimeout(() => {
      send<DishFigures>(endpoints.dishFigures(lang), 'POST', JSON.parse(asked))
        .then((figures) => {
          if (!live) return;
          noteOnce(id);
          setCounted({ of: id, figures, failed: false });
        })
        .catch(() => live && setCounted((now) => ({ of: id, figures: now.of === id ? now.figures : null, failed: true })));
    }, REST_MS);
    return () => {
      live = false;
      window.clearTimeout(timer);
    };
  }, [id, asked, isEmpty, lang, turn]);
  // another dish was opened: the figures of the last one do not belong to it
  return { figures: counted.of === id ? counted.figures : null, failed: counted.failed, again: () => setTurn((now) => now + 1) };
}
