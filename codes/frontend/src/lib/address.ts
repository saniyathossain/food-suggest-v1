// What a page keeps in its address after `?`, so a reload, a shared link and the way back find it as it was.

export const asked = (name: string): string => new URLSearchParams(location.search).get(name) ?? '';

export const askedList = (name: string): string[] => asked(name).split(',').map((one) => one.trim()).filter(Boolean);

/** Nothing takes the name away. The page does not move. */
export function setAsked(name: string, value: string): void {
  const address = new URL(location.href);
  if (value) address.searchParams.set(name, value);
  else address.searchParams.delete(name);
  history.replaceState(history.state, '', address);
}
