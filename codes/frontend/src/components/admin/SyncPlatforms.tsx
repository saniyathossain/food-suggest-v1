// The platforms tab: the places a source can be fetched from, as read from the table of presets (data, not code). Each row says what it
// gives and what it needs (a key, a limit), links to its documentation, and "Use this platform" opens the add dialog already filled in.
import { ExternalLink, Plus } from '@/components/icons/page';
import { Button } from '@/components/ui/button';
import { useI18n } from '@/lib/i18n';
import type { SyncPlatform } from '@/lib/types';

type Props = { platforms: SyncPlatform[]; onUse: (platform: SyncPlatform) => void };

export function SyncPlatforms({ platforms, onUse }: Props) {
  const { translate, lang } = useI18n();
  return (
    <ul className="grid gap-3 md:grid-cols-2">
      {platforms.map((item) => {
        const host = (() => {
          try {
            return new URL(item.base_url).host;
          } catch {
            return item.base_url;
          }
        })();
        return (
          <li key={item.slug} className="sw-card grid content-between gap-4">
            <div className="grid gap-2">
              <div className="flex flex-wrap items-center gap-2">
                <strong className="text-headline">{item.name}</strong>
                <span className="rounded-full bg-muted px-2.5 py-0.5 text-caption font-semibold">{translate(`admin.syncSources.kinds.${item.kind}`)}</span>
                {!item.can_save && <span className="rounded-full px-2.5 py-0.5 text-caption font-semibold text-muted-foreground ring-1 ring-[var(--sw-line)]">{translate('admin.syncSources.noMapperShort')}</span>}
              </div>
              <p className="font-mono text-footnote text-muted-foreground">{item.method.toUpperCase()} {host}</p>
              <p className="text-subhead text-muted-foreground">{item.note[lang] || item.note.en}</p>
            </div>
            <div className="flex flex-wrap items-center justify-between gap-3">
              <a href={item.docs_url} target="_blank" rel="noreferrer noopener" className="inline-flex items-center gap-1.5 text-footnote font-semibold underline-offset-4 transition-colors hover:text-foreground">
                {translate('admin.syncSources.platformDocs')}
                <ExternalLink size={14} />
              </a>
              <Button size="sm" icon={Plus} onClick={() => onUse(item)}>{translate('admin.syncSources.usePlatform')}</Button>
            </div>
          </li>
        );
      })}
    </ul>
  );
}
