// One plain sentence about the numbers on a page, worked out from the data it already holds (never invented, never a diagnosis), beside a
// small plate divided the same way. The caller builds the sentence from the dictionary, so it follows the language.
import { Plate, type Portion } from '@/components/charts';

export function Insight({ portions, children }: { portions: Portion[]; children: string }) {
  return (
    <p className="surface-soft flex w-full items-center gap-4 rounded-2xl p-4 text-subhead">
      <Plate portions={portions} className="size-14" />
      <span>{children}</span>
    </p>
  );
}
