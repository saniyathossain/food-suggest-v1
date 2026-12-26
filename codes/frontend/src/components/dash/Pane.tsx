// A part of the member's page: its name, one line about it, something at the right end, and what it shows.
import type { ReactNode } from 'react';
import type { Fruit } from '@/components/kit/fruittile';
import { whenSeen } from '@/lib/inview';
import { cn } from '@/lib/utils';

type Props = Readonly<{ id: string; title: string; lead?: ReactNode; aside?: ReactNode; fruit?: Fruit | undefined; className?: string | undefined; children: ReactNode }>;

/** `fruit`: on a pane of that fruit's glass, else on a plain one. */
export function Pane({ id, title, lead, aside, fruit, className, children }: Props) {
  return (
    <section ref={whenSeen} aria-labelledby={id} data-fruit={fruit} className={cn('dash-pane', fruit ? 'juice' : 'surface rounded-xl', className)}>
      <header>
        <h2 id={id}>{title}</h2>
        {aside}
        {lead && <p>{lead}</p>}
      </header>
      {children}
    </section>
  );
}
