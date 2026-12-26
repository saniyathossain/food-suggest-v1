// The parts of a loading shape. They stand in the classes of the real thing, so its paddings, columns and breakpoints are the real ones, and
// `Bones` paints what they mark (lib/ink.ts). Outside `Bones`, a bone paints itself.
import type { ReactNode } from 'react';
import { translate } from '@/lib/i18n';
import { ink } from '@/lib/ink';
import { readPrefs } from '@/lib/prefs';
import type { Lang } from '@/lib/types';
import { cn } from '@/lib/utils';

/** never seen: only how wide these letters are and where they break counts */
const FILLER: Record<Lang, string> = { bn: 'আজকের খাবার আর তার সময় ', en: 'what to eat and when to ' };

type SayProps = Readonly<{ as?: 'h1' | 'h2' | 'h3' | 'p' | 'span' | 'small' | 'strong' | 'b'; size: number; className?: string | undefined }>;

/** A text still to come, `size` letters long. It breaks into lines where the real one does. */
export function Say({ as: Tag = 'span', size, className }: SayProps) {
  const filler = FILLER[readPrefs().lang];
  return <Tag aria-hidden data-lines className={className}>{filler.repeat(Math.ceil(size / filler.length)).slice(0, size)}</Tag>;
}

export function Bone({ className = '' }: Readonly<{ className?: string | undefined }>) {
  return <span aria-hidden data-bone className={cn('shimmer block', !/(^|\s)rounded/.test(className) && 'rounded-md', className)} />;
}

/** A chart: a soft hill as high as its class makes it. */
export const HillBone = ({ className }: Readonly<{ className?: string | undefined }>) => <span aria-hidden data-bone="hill" className={cn('block w-full', className)} />;

type BonesProps = Readonly<{ children: ReactNode; className?: string | undefined; /** shapes of one name follow each other without melting */ name?: string | undefined }>;

/** The shape of something on its way: its panes, with the marked parts painted grey under one light. */
export function Bones({ children, className, name }: BonesProps) {
  return (
    <div role="status" aria-busy="true" aria-label={translate('common.loading')} className={cn('bones', className)}>
      {children}
      <i aria-hidden ref={ink} data-of={name} className="ink" />
    </div>
  );
}
