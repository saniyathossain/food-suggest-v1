// Writes lib/generated from what the project already has, so the app never holds a hand-made copy:
//   dtos.dart    the DTOs and enums named in tools/dtos.json and everything they are made of (from the ts-rs files; run `make types` first)
//   palette.dart  the colours of the web app (styles/tokens.css) named in tools/colours.mjs
//   icons.dart    the icons named in tools/icons.mjs
//   words_en.dart, words_bn.dart    every word of codes/frontend/src/lang, without those of the admin pages
// node tools/generate.mjs          writes them
// node tools/generate.mjs --check  fails when a file is not up to date
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { paletteOf } from './colours.mjs';
import { iconsOf } from './icons.mjs';
import { closure, dartOf, dartText, parseType } from './types.mjs';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const WEB = `${ROOT}../frontend/src/`;
const OUT = `${ROOT}lib/generated/`;
const HEAD = '// Written by tools/generate.mjs. Do not edit: change the source and run `make mobile-types`.\n// dart format off\n';

function types() {
  const all = new Map(readdirSync(`${WEB}generated`).filter((file) => file.endsWith('.ts')).map((file) => {
    const found = parseType(readFileSync(`${WEB}generated/${file}`, 'utf8'), file);
    return [found.name, found];
  }));
  const roots = JSON.parse(readFileSync(`${ROOT}tools/dtos.json`, 'utf8'));
  return `${HEAD}// ignore_for_file: lines_longer_than_80_chars\nimport 'package:pathya/shared/reading.dart';\n\n${dartOf(closure(all, roots), all).join('\n')}`;
}

function flat(tree, path = '', out = []) {
  for (const [key, value] of Object.entries(tree)) {
    if (typeof value === 'string') out.push([path + key, value]);
    else flat(value, `${path}${key}.`, out);
  }
  return out;
}

async function words(lang) {
  const rows = flat((await import(pathToFileURL(`${WEB}lang/${lang}.ts`)))[lang]);
  const name = lang === 'bn' ? 'banglaWords' : 'englishWords';
  return { keys: rows.map(([key]) => key), text: `${HEAD}// ignore_for_file: lines_longer_than_80_chars\nconst Map<String, String> ${name} = {\n${rows.map(([key, value]) => `  ${dartText(key)}: ${dartText(value)},`).join('\n')}\n};\n` };
}

const [english, bangla] = await Promise.all([words('en'), words('bn')]);
const missing = [...english.keys.filter((key) => !bangla.keys.includes(key)), ...bangla.keys.filter((key) => !english.keys.includes(key))];
if (missing.length > 0) throw new Error(`words in one language only: ${missing.join(', ')}`);

const palette = `${HEAD}import 'dart:ui';\n\n${paletteOf(readFileSync(`${WEB}styles/tokens.css`, 'utf8'))}`;
const files = { 'dtos.dart': types(), 'palette.dart': palette, 'words_en.dart': english.text, 'words_bn.dart': bangla.text };
const icons = await iconsOf(`${ROOT}../frontend/`);
if (icons) files['icons.dart'] = `${HEAD}// ignore_for_file: lines_longer_than_80_chars\n${icons}`;
mkdirSync(OUT, { recursive: true });
let old = 0;
for (const [name, text] of Object.entries(files)) {
  if (existsSync(OUT + name) && readFileSync(OUT + name, 'utf8') === text) continue;
  old += 1;
  if (process.argv.includes('--check')) console.error(`lib/generated/${name} is not up to date: run \`make mobile-types\``);
  else writeFileSync(OUT + name, text);
}
if (old > 0 && process.argv.includes('--check')) process.exit(1);
console.log(old > 0 ? `written: ${old} of ${Object.keys(files).length}` : 'up to date');
