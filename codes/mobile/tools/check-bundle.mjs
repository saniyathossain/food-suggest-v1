// Looks inside a built app. node tools/check-bundle.mjs <debug|production> <folder of the unpacked .app or .apk>
// Fails on a secret of the server, a private key, a path of this machine, symbol files, debug tools where they do not belong, plain http, and a
// question to the person that is not on the list (tools/permissions.mjs).
// Only the names of secrets are printed, never their values.
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { fileURLToPath } from 'node:url';
import { problemsOfPlist } from './permissions.mjs';

/** What a person downloads on mobile data. Raise it only with a reason written in the README. */
const MOST_MB = 24;
export const DEBUG_MARK = 'Pathya debug tools';

/** The settings of the server that must never be in an app: [name, value]. */
export function secretsIn(env) {
  return [...env.matchAll(/^([A-Z0-9_]*(?:TOKEN|SECRET|PASSWORD|PRIVATE|KEY)[A-Z0-9_]*)=["']?([^"'\n]{8,})/gm)].map(([, name, value]) => [name, value.trim()]);
}

/** Dart keeps a text as one byte a letter, or as two when it holds a letter outside Latin; both are looked for. */
const holds = (bytes, text) => bytes.includes(Buffer.from(text, 'utf8')) || bytes.includes(Buffer.from(text, 'utf16le'));

export function problemsOf({ variant, files, secrets, home }) {
  const problems = [];
  const isAnywhere = (text) => files.some(({ bytes }) => holds(bytes, text));
  for (const { name } of files) if (/\.(symbols|map|p12|pem|keystore|jks|mobileprovision\.bak)$|(^|\/)\.env/.test(name)) problems.push(`${name} does not belong in an app`);
  if (files.some(({ bytes }) => /-----BEGIN [A-Z ]*PRIVATE KEY-----\s*[A-Za-z0-9+/]{32}/.test(bytes.toString('latin1')))) problems.push('a private key is in the app');
  for (const [name, value] of secrets) if (isAnywhere(value)) problems.push(`the value of ${name} is in the app`);
  if (variant === 'production' && isAnywhere(home)) problems.push('a path of this machine is in the app');
  if (isAnywhere(DEBUG_MARK) !== (variant === 'debug')) problems.push(variant === 'debug' ? 'the debug tools are missing' : 'the debug tools are in the app');
  return problems;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const [variant, folder] = process.argv.slice(2);
  if (!['debug', 'production'].includes(variant) || !folder || !existsSync(folder)) {
    console.error('usage: node tools/check-bundle.mjs <debug|production> <folder of the unpacked app>');
    process.exit(2);
  }
  const files = readdirSync(folder, { recursive: true, withFileTypes: true }).filter((entry) => entry.isFile())
    .map((entry) => ({ name: `${entry.parentPath}/${entry.name}`.slice(folder.length + 1), bytes: readFileSync(`${entry.parentPath}/${entry.name}`) }));
  const env = fileURLToPath(new URL('../../../docker/.envs/app.env', import.meta.url));
  if (!existsSync(env)) console.warn('  docker/.envs/app.env is not here: its secrets were not looked for');
  const problems = problemsOf({ variant, files, secrets: existsSync(env) ? secretsIn(readFileSync(env, 'utf8')) : [], home: homedir() });
  if (files.length === 0) problems.push('the folder is empty');
  // built on a Mac, so its own reader of that file is there
  if (existsSync(`${folder}/Info.plist`)) problems.push(...problemsOfPlist(JSON.parse(execFileSync('plutil', ['-convert', 'json', '-o', '-', `${folder}/Info.plist`], { encoding: 'utf8' })), variant));
  const size = files.reduce((sum, { bytes }) => sum + bytes.length, 0) / 1e6;
  if (variant === 'production' && size > MOST_MB) problems.push(`${size.toFixed(1)} MB, more than the ${MOST_MB} MB we allow`);
  for (const problem of problems) console.error(`  ${variant}: ${problem}`);
  if (problems.length > 0) process.exit(1);
  console.log(`  ${variant}: ok, ${files.length} files, ${size.toFixed(1)} MB`);
}
