// Apply the saved theme and language before first paint (no flash), and ask for the first data in that language at once. A first visit
// follows the device: Bangla when it is the device's first language, else English (lib/prefs.ts reads it back from <html lang>).
// Kept as a file so the CSP needs no inline script.
(function () {
  var saved = {};
  try {
    saved = JSON.parse(localStorage.getItem('pathya.prefs') || '{}') || {};
  } catch (error) {}
  var first = (navigator.languages && navigator.languages[0]) || navigator.language || 'en';
  var root = document.documentElement;
  if (saved.theme) root.dataset.theme = saved.theme;
  // a link can ask for its language (?lang=bn, as the sitemap lists them)
  var asked = (/[?&]lang=(bn|en)\b/.exec(location.search) || [])[1];
  root.lang = asked || saved.lang || (/^bn\b/i.test(first) ? 'bn' : 'en');
  // the bar around the page (a phone's status bar, an installed app's title bar) takes the page's own ground; lib/prefs.ts keeps it so
  var dark = saved.theme === 'dark' || (saved.theme === 'auto' && matchMedia('(prefers-color-scheme: dark)').matches);
  if (dark) document.querySelector('meta[name="theme-color"]').content = '#100e0b';
  if (root.lang === 'bn') document.querySelector('link[rel="manifest"]').href = '/app.bn.webmanifest';
  // the reader's words, beside the app's first file instead of after it (the server names both files on <html>)
  var words = root.dataset[root.lang === 'bn' ? 'wordsBn' : 'wordsEn'];
  if (words) {
    var file = document.createElement('link');
    file.rel = 'modulepreload';
    file.crossOrigin = 'anonymous';
    file.href = words;
    document.head.appendChild(file);
  }
  function ask(address) {
    var link = document.createElement('link');
    link.rel = 'preload';
    link.as = 'fetch';
    link.crossOrigin = 'anonymous';
    link.href = address;
    document.head.appendChild(link);
  }
  ask('/api/v1/bootstrap?lang=' + root.lang);
  // and for what the page itself will ask first (the same addresses as `endpoints` in lib/api.ts)
  var lists = { '/foods': 'foods?lang=LANG&q=', '/recipes': 'recipes?lang=LANG', '/read': 'posts?lang=LANG' };
  var kinds = { condition: 'conditions', food: 'foods', recipe: 'recipes', read: 'posts' };
  var one = /^\/(condition|food|recipe|read)\/([a-z0-9-]+)\/?$/.exec(location.pathname);
  var own = one ? kinds[one[1]] + '/' + one[2] + '?lang=LANG' : lists[location.pathname];
  if (own) ask('/api/v1/' + own.replace('LANG', root.lang));
})();
