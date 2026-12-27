// Which top-level place a path belongs to, so the bar and the dock mark the right one while the reader is deep inside it
// (a food page lights Foods, a recipe lights Recipes). Today is only the front page; places with no link of their own return "".
const SECTIONS: [RegExp, string][] = [
  [/^\/plan(\/|$)/, '/plan'],
  [/^\/planner(\/|$)/, '/planner'],
  [/^\/fasting(\/|$)/, '/fasting'],
  [/^\/medicines(\/|$)/, '/medicines'],
  [/^\/(foods|food)(\/|$)/, '/foods'],
  [/^\/(recipes|recipe)(\/|$)/, '/recipes'],
  [/^\/(read)(\/|$)/, '/read'],
  [/^\/tools\/bmi(\/|$)/, '/tools/bmi'],
];

/** A dish that was put together has no page of its own: its slug is `idea-` and its seed. */
export const cookPath = (slug: string): string => (/^idea-\d+$/.test(slug) ? '/recipes/idea/cook' : `/recipe/${slug}/cook`);

/** Cook mode has the screen to itself: its own keys stand where the tab bar is elsewhere. */
export const isCooking = (path: string): boolean => /^\/(recipe\/[^/]+|recipes\/idea)\/cook\/?$/.test(path);

export function sectionOf(path: string): string {
  if (path === '/') return '/';
  return SECTIONS.find(([pattern]) => pattern.test(path))?.[1] ?? '';
}
