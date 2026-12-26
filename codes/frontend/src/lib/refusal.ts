// What went wrong, in the reader's language. The server answers a write in the language it was asked in (lib/api.ts sends it); what a reader
// meets while opening a page is told here from the kind of failure, never from the server's own short words.
import type { Translate } from '@/lib/i18n';
import { ApiError } from '@/lib/api';

const sentence = (words: string): string => words.charAt(0).toUpperCase() + words.slice(1);

/** Why a page or a part of it could not be shown. */
export function whyMissing(error: unknown, translate: Translate): string {
  const status = error instanceof ApiError ? error.status : 0;
  if (status === 404) return translate('refused.missing');
  if (status === 401) return translate('refused.signIn');
  if (status === 0) return translate('refused.line');
  return translate('common.error');
}

/** Why something was not saved: the first thing the server names, else what kind of failure it was. */
export function whyRefused(error: unknown, translate: Translate): string {
  if (!(error instanceof ApiError) || error.status === 0) return translate('refused.line');
  return sentence(Object.values(error.fields)[0] ?? error.message);
}
