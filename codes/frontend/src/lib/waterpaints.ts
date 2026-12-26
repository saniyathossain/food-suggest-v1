// The colours the water is drawn with, in order: components/kit/fact.tsx places one element per name inside the canvas, styles/facts.css
// colours it, lib/watertank.ts reads it.
export const PAINTS = ["far", "light", "clear", "skin", "body", "deep", "rim"] as const;
export type Paint = (typeof PAINTS)[number];

export type OpenTank = { fill: (share: number) => void; close: () => void };
