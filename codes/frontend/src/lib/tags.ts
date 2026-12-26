// An article's topic in the reader's language. Topics are stored as short English slugs; one without a translation shows its slug.
import type { Dictionary } from '@/lang/en';

export function topicName(tag: string, words: Dictionary): string {
  return (words.topics as Record<string, string>)[tag] ?? tag.replace(/-/g, ' ');
}
