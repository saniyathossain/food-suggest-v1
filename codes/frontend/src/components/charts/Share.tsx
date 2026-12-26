// A share as a slim tube of light: filled up to the value, a shallow well beyond it. Two boxes in CSS, no SVG, so a page of them costs
// nothing. A meter for screen readers; pass `label={null}` where the words beside it already say the share.
import type { CSSProperties } from 'react';
import { cn } from '@/lib/utils';

export function Share({ share, label, className }: Readonly<{ share: number; label: string | null; className?: string | undefined }>) {
  const value = Math.max(0, Math.min(1, share));
  const meter = label === null ? { 'aria-hidden': true } : { role: 'meter', 'aria-label': label, 'aria-valuemin': 0, 'aria-valuemax': 100, 'aria-valuenow': Math.round(value * 100) };
  return (
    <span {...meter} className={cn('share', className)} style={{ '--share': value } as CSSProperties}>
      <span className="share-fill" />
    </span>
  );
}
