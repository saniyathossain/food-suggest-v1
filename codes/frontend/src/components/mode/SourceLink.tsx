// Where a note comes from: the publisher, as a link when the source has an address.
import { ExternalLink } from '@/components/icons/page';
import type { Source } from '@/lib/types';

export function SourceLink({ source }: { source: Source | null }) {
  if (!source) return null;
  if (!source.url) return <span className="text-caption text-muted-foreground">{source.publisher}</span>;
  return (
    <a href={source.url} target="_blank" rel="noopener noreferrer" className="inline-block w-fit py-1 text-caption font-semibold text-primary">
      {source.publisher} <ExternalLink size={11} className="ml-0.5 inline align-[-0.05em]" />
    </a>
  );
}
