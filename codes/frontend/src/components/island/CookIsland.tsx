// The cooking timers in the island, on every page but cook mode itself (which shows them whole): the one that rings first counts down, and
// the island opens when its time is up. A press goes back to the pot.
import { useEffect, useState } from 'react';
import { Glyph } from '@/components/islandcn/glyph';
import { TimerGlyph } from '@/components/islandcn/glyphs';
import { ExpandedBottom, SensorRow } from '@/components/islandcn/island-layout';
import { CompactText, ContextLabel, ExpandedSubtitle, ExpandedValue, MinimalPair, withBubble } from '@/components/islandcn/island-text';
import { islandAccent, islandInk } from '@/components/islandcn/theme';
import { TickingTime } from '@/components/islandcn/ticking-time';
import { useActivity } from '@/components/islandcn/use-activity';
import { TICK_MS } from '@/lib/countdown';
import { digits, useI18n } from '@/lib/i18n';
import { navigate, usePath } from '@/lib/router';
import { cookPath, isCooking } from '@/lib/section';
import { clockText, isUp, useTimers, type CookTimer } from '@/lib/timers';

/** Draws again at the moment the next one ends. */
function useEnds(timers: readonly CookTimer[]): number {
  const [now, setNow] = useState(Date.now);
  const next = Math.min(...timers.flatMap(({ until }) => (until !== null && until > now ? [until] : [])));
  useEffect(() => {
    setNow(Date.now());
    if (!Number.isFinite(next)) return;
    const timer = window.setTimeout(() => setNow(Date.now()), Math.max(0, next - Date.now()) + 20);
    return () => window.clearTimeout(timer);
  }, [next, timers]);
  return now;
}

function TimerActivity({ timer, up }: Readonly<{ timer: CookTimer; up: boolean }>) {
  const { translate, lang } = useI18n();
  const accent = up ? islandAccent.green : islandAccent.orange;
  const { until, left, recipe } = timer;
  const text = (ms: number) => digits(clockText(Math.ceil(ms / TICK_MS)), lang);
  const name = timer.step === null ? translate('cook.ownName') : translate('cook.stepName', { n: timer.step + 1 });
  const controls = useActivity(() => {
    const count = up ? translate('cook.up') : <TickingTime source={until === null ? { kind: 'fixed', ms: left } : { kind: 'remaining', until }} format={text} />;
    const glyph = <Glyph icon={TimerGlyph} color={accent} />;
    return {
      id: 'cook-timer',
      priority: 1,
      label: `${name}: ${up ? translate('cook.up') : text(until === null ? left : until - Date.now())}`,
      ...(recipe ? { onPress: () => navigate(cookPath(recipe.slug)) } : {}),
      compact: withBubble({ leading: glyph, trailing: <CompactText color={up ? accent : islandInk.primary} style={{ paddingInlineStart: 4 }}>{count}</CompactText> }, glyph),
      minimal: <MinimalPair leading={glyph} trailing={<CompactText>{count}</CompactText>} />,
      expanded: {
        leading: <SensorRow glyph={<Glyph icon={TimerGlyph} color={accent} size={18} />}><ContextLabel>{name}</ContextLabel></SensorRow>,
        bottom: (
          <ExpandedBottom gap={6} style={{ paddingBottom: 10 }}>
            <ExpandedValue color={up ? accent : islandInk.primary}>{count}</ExpandedValue>
            {recipe && <ExpandedSubtitle>{recipe.title}</ExpandedSubtitle>}
          </ExpandedBottom>
        ),
      },
    };
  }, [until, left, up, name, recipe?.slug, lang, translate]);
  useEffect(() => {
    if (!up) return;
    controls.alert();
    navigator.vibrate?.([300, 150, 300]);
  }, [up, controls]);
  return null;
}

export function CookIsland() {
  const timers = useTimers();
  const now = useEnds(timers);
  const path = usePath();
  if (isCooking(path)) return null;
  const end = (timer: CookTimer) => timer.until ?? Infinity;
  const first = [...timers].sort((one, other) => end(one) - end(other))[0];
  return first ? <TimerActivity key={first.id} timer={first} up={isUp(first, now)} /> : null;
}
