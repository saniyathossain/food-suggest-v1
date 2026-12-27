// A part of the member's page: its name, one line about it, something at the right end, and what it shows.
import type { ReactNode } from 'react';
import type { AppIcon } from '@/components/icons';
import { Heading } from '@/components/kit/heading';
import type { Fruit } from '@/components/kit/fruittile';
import { whenSeen } from '@/lib/inview';
import { cn } from '@/lib/utils';

type Props = Readonly<{ id: string; icon: AppIcon; title: string; lead?: ReactNode; aside?: ReactNode; fruit?: Fruit | undefined; className?: string | undefined; children: ReactNode }>;

/** `fruit`: on a pane of that fruit's glass, else on a plain one. */
export function Pane({ id, icon, title, lead, aside, fruit, className, children }: Props) {
  return (
    <section ref={whenSeen} aria-labelledby={id} data-fruit={fruit} className={cn('dash-pane', fruit ? 'juice' : 'surface rounded-xl', className)}>
      <header>
        <Heading icon={icon} as="h2" id={id} className="">{title}</Heading>
        {aside}
        {lead && <p>{lead}</p>}
      </header>
      {children}
    </section>
  );
}
