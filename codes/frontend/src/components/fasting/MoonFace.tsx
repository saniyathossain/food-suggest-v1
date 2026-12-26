// The moon as it looks on a day of the lunar month: a sliver on the first days, whole around the 14th. A picture of the lunar date
// written beside it, so it is hidden from screen readers.
const MONTH = 29.53;
const RADIUS = 20;

/** The lit part: the half on the sun's side, and the edge between light and dark as half an ellipse. */
function litPath(age: number): string {
  const edge = Math.cos(2 * Math.PI * age);
  const width = Math.abs(edge) * RADIUS;
  return `M24 4A${RADIUS} ${RADIUS} 0 0 1 24 44A${width} ${RADIUS} 0 0 ${edge > 0 ? 0 : 1} 24 4Z`;
}

export function MoonFace({ day, className }: Readonly<{ day: number; className?: string | undefined }>) {
  const age = Math.min(0.99, (day + 0.3) / MONTH);
  return (
    <svg viewBox="0 0 48 48" className={className} aria-hidden>
      <circle className="moon-dark" cx="24" cy="24" r={RADIUS} />
      <path className="moon-lit" d={litPath(age)} transform={age > 0.5 ? 'matrix(-1 0 0 1 48 0)' : undefined} />
    </svg>
  );
}
