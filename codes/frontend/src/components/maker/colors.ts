// The colour of an ingredient on the rim of the plate and beside its name: by its place in the list, six at most; the rest share a grey.
const COLORS = ['var(--chart-1)', 'var(--chart-2)', 'var(--chart-3)', 'var(--chart-4)', 'var(--chart-5)', 'var(--chart-6)'];
const REST = 'var(--muted-foreground)';

export const colorOf = (place: number): string => COLORS[place] ?? REST;
