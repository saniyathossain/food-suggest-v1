// Small page-level switches for the glass layer (styles/glass.css): <html data-hidden> while the tab is in the background, so every
// CSS animation pauses and a hidden tab costs nothing; and <html data-nav> starts at "peer" so the first transition has a direction.
export function installChrome(): void {
  const root = document.documentElement;
  const sync = () => {
    if (document.hidden) root.dataset.hidden = '';
    else delete root.dataset.hidden;
  };
  sync();
  document.addEventListener('visibilitychange', sync);
  root.dataset.nav = 'peer';
}
