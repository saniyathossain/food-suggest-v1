// The name of a part with its sign in front, on the first line however many follow.
import type { ReactNode } from 'react';
import type { AppIcon } from '@/components/icons';
import { cn } from '@/lib/utils';

type Props = Readonly<{ icon: AppIcon; as?: 'h2' | 'h3'; id?: string | undefined; className?: string | undefined; children: ReactNode }>;

export function Heading({ icon: Glyph, as: Tag = 'h3', id, className, children }: Props) {
  return (
    <Tag id={id} className={cn('signed-title', className ?? 'text-headline')}>
      <span aria-hidden><Glyph size="1.15em" /></span>
      <span className="min-w-0">{children}</span>
    </Tag>
  );
}
