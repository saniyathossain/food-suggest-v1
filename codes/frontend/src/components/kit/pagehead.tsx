// The head of a page: a sign of coloured glass, the page's name, one line about it, and room for its actions.
import type { ReactNode } from 'react';
import type { AppIcon } from '@/components/icons';
import { tone } from '@/lib/utils';

export function PageHead({ icon: Glyph, title, lead, color, children }: Readonly<{ icon: AppIcon; title: ReactNode; lead?: ReactNode; color: string; children?: ReactNode }>) {
  return (
    <header className="page-head">
      <span className="tile page-sign" style={tone(color)} aria-hidden>
        <Glyph size={28} />
      </span>
      <div className="page-head-words">
        <h1>{title}</h1>
        {lead && <p>{lead}</p>}
      </div>
      {children}
    </header>
  );
}
