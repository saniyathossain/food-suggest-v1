// Fails the build when a file that reaches the browser uses what the house rules forbid: the browser's own dialogs (confirm / alert /
// prompt), raw HTML injection, script addresses or eval, or that reads words through `t` instead of `translate`. Reads src, public and index.html. Run by `npm run build` and `npm run check`.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';

const DIALOG = '(confirm|alert|prompt)';
const RULES = [
  [new RegExp(String.raw`\b(window|globalThis|self|top|parent)(\.|\?\.)${DIALOG}\b|\b(window|globalThis|self)\[['"\`]${DIALOG}['"\`]\]`), 'native dialog: use confirmDialog() or notice() from lib/confirm'],
  [/(^|[^\w.$])(confirm|prompt)\(/, 'native dialog: use confirmDialog() from lib/confirm'],
  [/(^|[\s;{(!&|?:])alert\(/, 'native alert: use notice() from lib/confirm or toast()', /[\\/](islandcn|island)[\\/]/], // the island's own alert()
  [/dangerouslySetInnerHTML|\.(innerHTML|outerHTML)\s*\+?=[^=]|insertAdjacentHTML|createContextualFragment|document\.write(ln)?\(|srcdoc/i, 'raw HTML injection (XSS): render text, never markup'],
  [/['"`]\s*javascript:/i, 'script address (XSS): use an event handler'],
  [/(^|[^\w.])eval\(|new Function\(|set(Timeout|Interval)\(\s*['"`]/, 'running text as code is forbidden'],
  [/\{[^}=]*\bt\b[^}=]*\} = useI18n\(\)|\buseT\(|(^|[^\w.$])t\(['"`]|import \{[^}]*\bt\b[^}]*\} from '@\/lib\/i18n'/, "words: `translate('key')` from useI18n() or lib/i18n, never `t`"],
  [/font-?family:\s*['"`](?!var\()/i, 'a font by name: the two faces of the app are in styles/tokens.css, use var(--font-sans) or var(--font-display)'],
  [/<script(?![^>]*\ssrc=)[^>]*>|\son(click|load|error|submit)="/i, 'inline script: the CSP blocks it'],
];

function walk(path, out = []) {
  if (statSync(path).isDirectory()) readdirSync(path).forEach((name) => walk(join(path, name), out));
  else if (/\.(ts|tsx|js|mjs|html|svg)$/.test(path) && !/[\\/]generated[\\/]/.test(path)) out.push(path);
  return out;
}

let bad = 0;
for (const file of ['src', 'public', 'index.html'].flatMap((path) => walk(path))) {
  readFileSync(file, 'utf8').split('\n').forEach((line, index) => {
    if (/^\s*(\/\/|\*|\/\*)/.test(line)) return;
    for (const [pattern, why, except] of RULES) {
      if (!pattern.test(line) || except?.test(file)) continue;
      console.error(`${file}:${index + 1}: ${why}\n    ${line.trim().slice(0, 200)}`);
      bad += 1;
    }
  });
}
if (bad > 0) {
  console.error(`\n${bad} forbidden call${bad === 1 ? '' : 's'} found.`);
  process.exit(1);
}
