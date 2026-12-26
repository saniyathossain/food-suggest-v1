// Liquid glass: near its rim the pane bends what lies behind it, as a real drop does. The bend is a displacement map drawn from the pane's own
// outline: the outline is softened into a hill, and the hill's slope says how far, and which way, each pixel looks aside. Only Chromium can
// run such a filter behind an element; elsewhere, on a strained device and where less transparency is asked for, the plain blur stays.
import { useEffect, type RefObject } from 'react';

const SVG = 'http://www.w3.org/2000/svg';
/** the map is drawn at this share of the pane's size: a slope is smooth, so nothing is lost */
const SCALE = 0.5;
const MIDDLE = 128;

type Bend = Readonly<{ width: number; height: number; outline: string; rim?: number; reach?: number; after?: string | undefined }>;

const isAble = (): boolean =>
  'chrome' in window &&
  !('strained' in document.documentElement.dataset) &&
  !window.matchMedia('(prefers-reduced-transparency: reduce), (prefers-contrast: more)').matches;

function slopeMap(width: number, height: number, outline: string, rim: number): string | null {
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round(width * SCALE));
  canvas.height = Math.max(1, Math.round(height * SCALE));
  const pen = canvas.getContext('2d', { willReadFrequently: true });
  if (!pen) return null;
  pen.filter = `blur(${rim * SCALE}px)`;
  pen.scale(SCALE, SCALE);
  pen.fill(new Path2D(outline));
  const { width: columns, height: rows } = canvas;
  const hill = pen.getImageData(0, 0, columns, rows).data;
  const heightAt = (column: number, row: number) => hill[(Math.min(rows - 1, Math.max(0, row)) * columns + Math.min(columns - 1, Math.max(0, column))) * 4 + 3] ?? 0;
  const map = pen.createImageData(columns, rows);
  // the steepest slope of a softened edge, in steps of the hill's height per pixel
  const steepest = 255 / (rim * SCALE * Math.sqrt(2 * Math.PI));
  for (let row = 0; row < rows; row += 1) {
    for (let column = 0; column < columns; column += 1) {
      const place = (row * columns + column) * 4;
      map.data[place] = MIDDLE + (127 * (heightAt(column + 1, row) - heightAt(column - 1, row))) / 2 / steepest;
      map.data[place + 1] = MIDDLE + (127 * (heightAt(column, row + 1) - heightAt(column, row - 1))) / 2 / steepest;
      map.data[place + 2] = MIDDLE;
      map.data[place + 3] = 255;
    }
  }
  pen.putImageData(map, 0, 0);
  return canvas.toDataURL();
}

function filterNode(id: string, { width, height, reach = 34 }: Bend, map: string): SVGSVGElement {
  const make = (name: string, attributes: Record<string, string | number>) => {
    const node = document.createElementNS(SVG, name);
    for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, String(value));
    return node;
  };
  const sheet = make('svg', { width: 0, height: 0, 'aria-hidden': 'true' }) as SVGSVGElement;
  sheet.style.position = 'absolute';
  const filter = make('filter', { id, x: 0, y: 0, width, height, filterUnits: 'userSpaceOnUse', primitiveUnits: 'userSpaceOnUse', 'color-interpolation-filters': 'sRGB' });
  filter.append(
    make('feImage', { href: map, x: 0, y: 0, width, height, preserveAspectRatio: 'none', result: 'slope' }),
    make('feDisplacementMap', { in: 'SourceGraphic', in2: 'slope', scale: reach * 2, xChannelSelector: 'R', yChannelSelector: 'G' }),
  );
  sheet.append(filter);
  return sheet;
}

let count = 0;

/** Bends what lies behind `pane`. Returns how to undo it. */
export function bend(pane: HTMLElement, options: Bend): () => void {
  const nothing = () => undefined;
  if (!isAble() || options.width < 1 || options.height < 1) return nothing;
  const map = slopeMap(options.width, options.height, options.outline, options.rim ?? 9);
  if (!map) return nothing;
  count += 1;
  const id = `bend-${count}`;
  const sheet = filterNode(id, options, map);
  document.body.append(sheet);
  const glass = `url(#${id}) ${options.after ?? 'blur(2px) saturate(1.5)'}`;
  pane.style.setProperty('backdrop-filter', glass);
  return () => {
    sheet.remove();
    pane.style.removeProperty('backdrop-filter');
  };
}

/** The outline of a rounded box, for `bend`. */
export function roundedBox(width: number, height: number, radius: number): string {
  const corner = Math.min(radius, width / 2, height / 2);
  const arc = `A ${corner} ${corner} 0 0 1`;
  return `M ${corner} 0 L ${width - corner} 0 ${arc} ${width} ${corner} L ${width} ${height - corner} ${arc} ${width - corner} ${height} L ${corner} ${height} ${arc} 0 ${height - corner} L 0 ${corner} ${arc} ${corner} 0 Z`;
}

/** Bends what lies behind a rounded pane, and again when its size changes. `after` is the blur and strength of the glass itself. */
export function useBend(host: RefObject<HTMLElement | null>, after: string) {
  useEffect(() => {
    const pane = host.current;
    if (!pane || !isAble()) return;
    let undo = () => {};
    const observer = new ResizeObserver(() => {
      undo();
      const { offsetWidth: width, offsetHeight: height } = pane;
      undo = bend(pane, { width, height, outline: roundedBox(width, height, parseFloat(getComputedStyle(pane).borderTopLeftRadius)), reach: 20, after });
    });
    observer.observe(pane);
    return () => {
      observer.disconnect();
      undo();
    };
  }, [host, after]);
}
