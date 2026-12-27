// A list that is asked for again while the last question is still out (a filter, a page): only the newest answer may land. The promise of an
// overtaken question never settles, so neither its rows, its error nor its "done" reach the page.
import { useCallback, useRef } from 'react';

export function useNewest(): <Body>(asked: Promise<Body>) => Promise<Body> {
  const turn = useRef(0);
  return useCallback((asked) => {
    turn.current += 1;
    const mine = turn.current;
    return new Promise((resolve, reject) => {
      asked.then((body) => mine === turn.current && resolve(body), (error: unknown) => mine === turn.current && reject(error));
    });
  }, []);
}
