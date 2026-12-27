// Language and theme, the two choices every page offers (top bar on a wide screen, the menu sheet on a phone). Both switch with a
// view transition (lib/switching): the theme grows from the pressed control, the language crossfades.
import type { ReactNode } from 'react';
import { Monitor, Moon, Sun } from '@/components/icons';
import { BanglaWord } from '@/components/kit/bangla';
import { LiquidPill, useLiquid } from '@/components/kit/liquid';
import { useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import type { Lang, ThemeMode } from '@/lib/types';
import { cn } from '@/lib/utils';

/** The switch code (view transitions, flushSync) is its own small chunk, fetched on first use or when the browser is idle. */
const switching = () => import('@/lib/switching');

const THEMES: { value: ThemeMode; Glyph: typeof Sun }[] = [
  { value: 'light', Glyph: Sun },
  { value: 'auto', Glyph: Monitor },
  { value: 'dark', Glyph: Moon },
];

const LANGS: { value: Lang; label: ReactNode; name: string }[] = [
  { value: 'en', label: 'EN', name: 'English' },
  { value: 'bn', label: <BanglaWord />, name: 'বাংলা' },
];

const compact = 'key press grid size-10 shrink-0 cursor-pointer place-items-center rounded-full text-footnote font-bold';

/** One press to the other language, named in that language. */
export function LanguageButton({ className }: { className?: string | undefined }) {
  const { translate, lang } = useI18n();
  const other = LANGS.find((option) => option.value !== lang) ?? LANGS[0]!;
  return (
    <button type="button" lang={other.value} className={cn(compact, className)} title={other.name} aria-label={`${translate('prefs.language')}: ${other.name}`} onClick={() => void switching().then((module) => module.switchLang(other.value))}>
      {other.label}
    </button>
  );
}

/** The top bar's compact pair: one button switches the language, one cycles the theme (light → dark → auto). */
export function PreferenceButtons({ className }: { className?: string | undefined }) {
  const { translate } = useI18n();
  const { theme } = usePrefs();
  const order: ThemeMode[] = ['light', 'dark', 'auto'];
  const next = order[(order.indexOf(theme) + 1) % order.length] ?? 'light';
  const Current = THEMES.find((option) => option.value === theme)?.Glyph ?? Sun;
  return (
    <div className={cn('flex items-center gap-1.5', className)}>
      <LanguageButton />
      <button type="button" className={compact} title={`${translate('prefs.theme')}: ${translate(`theme.${theme}`)}`} aria-label={`${translate('prefs.theme')}: ${translate(`theme.${theme}`)} → ${translate(`theme.${next}`)}`} onClick={(event) => {
        const origin = { currentTarget: event.currentTarget };
        void switching().then((module) => module.switchTheme(next, origin));
      }}>
        <Current size={18} />
      </button>
    </div>
  );
}

export function Preferences({ className }: { className?: string | undefined }) {
  const { translate, lang } = useI18n();
  const { theme } = usePrefs();
  const tongue = useLiquid<HTMLDivElement>(lang);
  const light = useLiquid<HTMLDivElement>(theme);
  return (
    <div className={cn('flex items-center gap-2', className)}>
      <div ref={tongue.host} data-liquid className="seg seg-sm liquid-host" role="group" aria-label={translate('prefs.language')}>
        <LiquidPill pill={tongue.pill} />
        {LANGS.map((option) => (
          <button key={option.value} type="button" lang={option.value} aria-pressed={option.value === lang} aria-label={option.name} title={option.name} onClick={() => option.value !== lang && void switching().then((module) => module.switchLang(option.value))}>
            {option.label}
          </button>
        ))}
      </div>
      <div ref={light.host} data-liquid className="seg seg-sm liquid-host" role="group" aria-label={translate('prefs.theme')}>
        <LiquidPill pill={light.pill} />
        {THEMES.map(({ value, Glyph }) => (
          <button key={value} type="button" aria-pressed={value === theme} aria-label={translate(`theme.${value}`)} title={translate(`theme.${value}`)} onClick={(event) => {
            if (value === theme) return;
            const origin = { currentTarget: event.currentTarget };
            void switching().then((module) => module.switchTheme(value, origin));
          }}>
            <Glyph size={15} />
          </button>
        ))}
      </div>
    </div>
  );
}
