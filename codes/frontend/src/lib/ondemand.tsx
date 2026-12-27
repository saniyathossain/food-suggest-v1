// A page whose code is fetched on demand. React's own `lazy` shows the fallback once even when the code is already here, and what has been
// shown stays for 300 ms; this draws the page at once when its code is here, and waits only when it is not.
import { use, type ComponentType } from 'react';

const TRY_AGAIN_MS = 1000;

export interface OnDemand<Props> {
  Page: ComponentType<Props>;
  /** Fetches the code; the same promise for everybody who asks meanwhile. */
  load: () => Promise<ComponentType<Props>>;
}

export function onDemand<Props extends object>(fetchCode: () => Promise<{ default: ComponentType<Props> }>): OnDemand<Props> {
  let code: ComponentType<Props> | undefined;
  let coming: Promise<ComponentType<Props>> | undefined;
  const load = (): Promise<ComponentType<Props>> => {
    coming ??= fetchCode().then(
      (module) => (code = module.default),
      (error: unknown) => {
        // the page says what went wrong (ErrorBoundary); the next visit is another try
        window.setTimeout(() => (coming = undefined), TRY_AGAIN_MS);
        throw error;
      },
    );
    return coming;
  };
  function Page(props: Props) {
    const Code = code ?? use(load());
    return <Code {...props} />;
  }
  return { Page, load };
}
