// The outline of a callout: a rounded body, a neck that thins out like a stretched drop, and a bead at the end that sits on the thing it
// speaks of. Always the same list of commands, so one outline flows into another (CSS interpolates path()).

export type Box = Readonly<{ x: number; y: number; w: number; h: number }>;
export type Spot = Readonly<{ x: number; y: number }>;

type Outline = Readonly<{ body: Box; bead: Spot; radius: number; beadRadius: number }>;

/** half the neck's width where it leaves the body, and at its thinnest */
const ROOT = 17;
const WAIST = 3.2;
/** how far round the bead the neck takes hold, in radians */
const HOLD = 0.72;

const text = (value: number): string => value.toFixed(2);

/** The outline as SVG path data. The bead may lie to the right or to the left of the body. */
export function droplet({ body, bead, radius, beadRadius }: Outline): string {
  const isRight = bead.x > body.x + body.w / 2;
  // drawn for a bead on the right; the other side is its mirror image
  const flip = (x: number) => (isRight ? x : 2 * body.x + body.w - x);
  const at = (x: number, y: number) => `${text(flip(x))} ${text(y)}`;
  const sweep = isRight ? 1 : 0;
  const left = body.x;
  const right = body.x + body.w;
  const bottom = body.y + body.h;
  const corner = Math.min(radius, body.w / 2, body.h / 2);
  const root = Math.max(1, Math.min(ROOT, body.h / 2 - corner));
  const rootY = Math.min(Math.max(bead.y, body.y + corner + root), bottom - corner - root);
  const beadX = flip(bead.x);
  const length = Math.max(1, Math.hypot(beadX - right, bead.y - rootY));
  const along = { x: (beadX - right) / length, y: (bead.y - rootY) / length };
  // a point beside the axis: `far` from the body along it, `off` to its side (negative is the upper side)
  const beside = (far: number, off: number) => at(right + along.x * far - along.y * off, rootY + along.y * far + along.x * off);
  const waist = length * 0.5;
  const grip = length - beadRadius * Math.cos(HOLD);
  const gripOff = beadRadius * Math.sin(HOLD);
  const arc = `A ${text(corner)} ${text(corner)} 0 0 ${sweep}`;
  return [
    `M ${at(left + corner, body.y)}`,
    `L ${at(right - corner, body.y)}`,
    `${arc} ${at(right, body.y + corner)}`,
    `L ${at(right, rootY - root)}`,
    `C ${at(right, rootY - root * 0.35)} ${beside(waist * 0.35, -WAIST)} ${beside(waist, -WAIST)}`,
    `C ${beside(waist + (grip - waist) * 0.5, -WAIST)} ${beside(grip - gripOff * 0.6, -gripOff * 0.72)} ${beside(grip, -gripOff)}`,
    `A ${text(beadRadius)} ${text(beadRadius)} 0 1 ${sweep} ${beside(grip, gripOff)}`,
    `C ${beside(grip - gripOff * 0.6, gripOff * 0.72)} ${beside(waist + (grip - waist) * 0.5, WAIST)} ${beside(waist, WAIST)}`,
    `C ${beside(waist * 0.35, WAIST)} ${at(right, rootY + root * 0.35)} ${at(right, rootY + root)}`,
    `L ${at(right, bottom - corner)}`,
    `${arc} ${at(right - corner, bottom)}`,
    `L ${at(left + corner, bottom)}`,
    `${arc} ${at(left, bottom - corner)}`,
    `L ${at(left, body.y + corner)}`,
    `${arc} ${at(left + corner, body.y)}`,
    'Z',
  ].join(' ');
}
