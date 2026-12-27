// A small bar series for the admin dashboards: one bar per point, its words and value on hover, a text summary for screen readers. (Admin only;
// the app's own chart kit lives in components/charts.)
export interface Bar { key: string; value: number; words: string }

export function MiniBars({ points, label }: Readonly<{ points: Bar[]; label: string }>) {
  const peak = Math.max(1, ...points.map((point) => point.value));
  return (
    <figure className="grid gap-1.5">
      <div role="img" aria-label={label} className="flex h-24 items-end gap-0.5 border-b">
        {points.map((point) => (
          <span key={point.key} title={point.words} className="flex h-full flex-1 items-end">
            <span className="w-full rounded-t-[3px] bg-leaf" style={{ height: `${(point.value / peak) * 100}%`, minHeight: point.value > 0 ? 2 : 0 }} />
          </span>
        ))}
      </div>
      <figcaption className="flex justify-between text-caption text-muted-foreground">
        <span>{points[0]?.words.split(':')[0]}</span>
        <span>{points.at(-1)?.words.split(':')[0]}</span>
      </figcaption>
    </figure>
  );
}
