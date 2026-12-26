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
  root.lang = saved.lang || (/^bn\b/i.test(first) ? 'bn' : 'en');
  var link = document.createElement('link');
  link.rel = 'preload';
  link.as = 'fetch';
  link.crossOrigin = 'anonymous';
  link.href = '/api/v1/bootstrap?lang=' + root.lang;
  document.head.appendChild(link);
})();
