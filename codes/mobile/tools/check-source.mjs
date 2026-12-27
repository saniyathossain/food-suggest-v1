// Fails when a Dart file breaks a rule of aidlc-docs/mobile-flutter-2026-12-26/rules.md that a machine can see. node tools/check-source.mjs
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { problemsOfManifest } from './permissions.mjs';

// a layer may import from itself and from those before it
const LAYERS = ['shared', 'generated', 'domain', 'config', 'infra', 'services', 'state', 'kit', 'debug', 'app'];
const MOST_LINES = 400;
const RULES = [
  [/(^|[^\w.$])t\(\s*['"]|\b(String|Translate)\s+(Function\([^)]*\)\s+)?t\b\s*[=(]/, "words: `translate('key')`, never `t`"],
  [/\b(print|debugPrint)\(/, 'use the logger: it masks what is private', /^lib\/infra\/logger\.dart$/],
  [/\bColor\(0x|\bColors\.(?!transparent)\w|\bColor\.from(ARGB|RGBO)\(/, 'colours come from shared/tokens.dart', /^lib\/shared\/tokens\.dart$/],
  [/\bshow(Adaptive)?Dialog(<[^>]*>)?\(|\bAlertDialog\b/, 'ask with our own sheet, not the system box', /^lib\/kit\//],
  [/package:http\/|\bHttpClient\(/, 'only infra talks to the network', /^(lib|test)\/infra\//],
  [/flutter_secure_storage|package:drift\//, 'only infra touches storage', /^(lib|test)\/infra\//],
  [/flutter_local_notifications|package:timezone\//, 'only infra sets reminders', /^(lib|test)\/infra\//],
  [/badCertificateCallback/, 'a certificate is never waved through'],
  [/http:\/\//, 'plain http is only known to the address rules', /^(lib\/domain\/server_address\.dart|test\/)/],
  [/[\u0980-\u09FF]/, 'words belong in the language files', /^(lib\/shared\/(digits|language)\.dart|test\/)/],
];

export function problemsIn(file, source, words) {
  const problems = [];
  const lines = source.split('\n');
  const layer = file.split('/')[1];
  if (lines.length > MOST_LINES) problems.push([1, `${lines.length} lines, at most ${MOST_LINES}`]);
  if (file.startsWith('lib/') && file.split('/').length > 2 && !LAYERS.includes(layer)) problems.push([1, `no layer is called ${layer}`]);
  lines.forEach((line, index) => {
    if (/^\s*\/\//.test(line)) return;
    for (const [pattern, why, except] of RULES) if (pattern.test(line) && !except?.test(file)) problems.push([index + 1, why]);
    const from = /^\s*(?:import|export)\s+'package:pathya\/([^/']+)\//.exec(line)?.[1];
    if (from && file.startsWith('lib/') && LAYERS.includes(layer) && LAYERS.indexOf(from) > LAYERS.indexOf(layer)) problems.push([index + 1, `${layer} may not import ${from}`]);
    // a test's helpers have no package name
    if (file.startsWith('lib/') && /^\s*import\s+'\.\.?\//.test(line)) problems.push([index + 1, 'import by package name, so that the layer shows']);
  });
  for (const found of source.matchAll(/\btranslate\(\s*'([^'$]+)'/g)) {
    if (!words.has(found[1])) problems.push([source.slice(0, found.index).split('\n').length, `no word is called ${found[1]}`]);
  }
  return problems;
}

function walk(path, out = []) {
  if (!existsSync(path)) return out;
  if (statSync(path).isDirectory()) readdirSync(path).forEach((name) => walk(join(path, name), out));
  else if (path.endsWith('.dart')) out.push(path);
  return out;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const root = fileURLToPath(new URL('..', import.meta.url));
  const words = new Set([...readFileSync(`${root}lib/generated/words_en.dart`, 'utf8').matchAll(/^ {2}'([^']+)':/gm)].map((found) => found[1]));
  let bad = 0;
  for (const path of ['lib', 'test'].flatMap((folder) => walk(join(root, folder)))) {
    const file = relative(root, path).split(sep).join('/');
    if (file.startsWith('lib/generated/')) continue;
    for (const [line, why] of problemsIn(file, readFileSync(path, 'utf8'), words)) { console.error(`${file}:${line}: ${why}`); bad += 1; }
  }
  const manifest = 'android/app/src/main/AndroidManifest.xml';
  for (const why of problemsOfManifest(readFileSync(join(root, manifest), 'utf8'))) { console.error(`${manifest}: ${why}`); bad += 1; }
  if (bad > 0) { console.error(`\n${bad} rule${bad === 1 ? '' : 's'} broken.`); process.exit(1); }
  console.log('source: ok');
}
