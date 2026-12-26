// What a cut-out food looks like from outside: its left and right edge on every row and the row's own colour, read once from the picture's
// pixels. A callout uses it to touch the food where the food really is.
const COLUMNS = 96;
const ROWS = 48;
const SOLID = 140;

/** One row's edges as shares of the drawn picture (0 to 1) and its mean colour as "r g b", or null where the row is empty. */
export type Row = Readonly<{ left: number; right: number; colour: string }> | null;

function readRow(data: Uint8ClampedArray, row: number): Row {
  let first = -1;
  let last = -1;
  let count = 0;
  const sum = [0, 0, 0];
  for (let column = 0; column < COLUMNS; column += 1) {
    const at = (row * COLUMNS + column) * 4;
    if ((data[at + 3] ?? 0) <= SOLID) continue;
    if (first < 0) first = column;
    last = column;
    count += 1;
    for (const part of [0, 1, 2]) sum[part] = (sum[part] ?? 0) + (data[at + part] ?? 0);
  }
  if (count === 0) return null;
  return { left: first / COLUMNS, right: (last + 1) / COLUMNS, colour: sum.map((value) => Math.round(value / count)).join(' ') };
}

export function silhouette(picture: HTMLImageElement): Row[] | null {
  const canvas = document.createElement('canvas');
  canvas.width = COLUMNS;
  canvas.height = ROWS;
  const pen = canvas.getContext('2d', { willReadFrequently: true });
  if (!pen) return null;
  try {
    pen.drawImage(picture, 0, 0, COLUMNS, ROWS);
    const { data } = pen.getImageData(0, 0, COLUMNS, ROWS);
    return Array.from({ length: ROWS }, (_, row) => readRow(data, row));
  } catch {
    // a picture from another origin may be shown but not read
    return null;
  }
}
