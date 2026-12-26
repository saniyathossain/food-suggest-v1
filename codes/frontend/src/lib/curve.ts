// A soft line through points that never overshoots them (monotone cubic), so a quiet day never dips below zero. It comes in pieces, one
// between each two neighbours, because a chart draws the way across days without a figure fainter than the rest.
export type Spot = Readonly<{ x: number; y: number }>;

function tangentsOf(spots: readonly Spot[]): number[] {
  const slopes = spots.slice(1).map((spot, index) => {
    const before = spots[index] ?? spot;
    return (spot.y - before.y) / (spot.x - before.x || 1);
  });
  return spots.map((_, index) => {
    const before = slopes[index - 1] ?? slopes[index] ?? 0;
    const after = slopes[index] ?? before;
    return before * after <= 0 ? 0 : (before + after) / 2;
  });
}

const short = (value: number): string => value.toFixed(1);

/** The bend from each point to the next, without the move to its start: "C…". */
export function bendsOf(spots: readonly Spot[]): string[] {
  const tangents = tangentsOf(spots);
  return spots.slice(1).map((to, index) => {
    const from = spots[index] ?? to;
    const third = (to.x - from.x) / 3;
    return `C${short(from.x + third)},${short(from.y + (tangents[index] ?? 0) * third)} ${short(to.x - third)},${short(to.y - (tangents[index + 1] ?? 0) * third)} ${short(to.x)},${short(to.y)}`;
  });
}

export const start = ({ x, y }: Spot): string => `M${short(x)},${short(y)}`;
