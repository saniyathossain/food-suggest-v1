// Printing one list alone: the caller draws a `.paper-list` (outside the page) while `printing`, and the print styles in
// styles/base.css leave everything else off the paper.
import { useEffect, useState } from 'react';

export function usePrint() {
  const [printing, setPrinting] = useState(false);
  useEffect(() => {
    if (!printing) return;
    const page = document.documentElement;
    const done = () => setPrinting(false);
    page.dataset.paper = 'list';
    window.addEventListener('afterprint', done);
    window.print();
    return () => {
      delete page.dataset.paper;
      window.removeEventListener('afterprint', done);
    };
  }, [printing]);
  return { printing, print: () => setPrinting(true) };
}
