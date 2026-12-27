// Settles what the next build is: node tools/variant.mjs <debug|production> [server]
// Writes config/build.json (read by Dart through --dart-define-from-file), ios/Flutter/Variant.xcconfig and android/variant.properties. None goes into git.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const VARIANTS = { debug: { name: 'Pathya Debug', suffix: '.debug' }, production: { name: 'Pathya', suffix: '' } };

const [variant, given] = process.argv.slice(2);
const chosen = VARIANTS[variant];
if (!chosen) {
  console.error('usage: node tools/variant.mjs <debug|production> [server]');
  process.exit(2);
}
const settings = JSON.parse(readFileSync(`${ROOT}config/${variant}.json`, 'utf8'));
const server = given ?? settings.SERVER;
if (!server) {
  console.error(`config/${variant}.json has no SERVER yet: give the address as the second word`);
  process.exit(1);
}
if (variant === 'production' && !server.startsWith('https://')) {
  console.error('production speaks https only');
  process.exit(1);
}
const secret = Object.keys(settings).find((name) => /TOKEN|SECRET|PASSWORD|PRIVATE|KEY/i.test(name));
if (secret) {
  console.error(`${secret} looks like a secret: anybody can read what is built into an app`);
  process.exit(1);
}
const version = /^version: ([\d.]+)/m.exec(readFileSync(`${ROOT}pubspec.yaml`, 'utf8'))[1];
writeFileSync(`${ROOT}config/build.json`, `${JSON.stringify({ ...settings, VARIANT: variant, SERVER: server, VERSION: version }, null, 2)}\n`);
writeFileSync(`${ROOT}ios/Flutter/Variant.xcconfig`, `APP_NAME = ${chosen.name}\nAPP_ID_SUFFIX = ${chosen.suffix}\n`);
writeFileSync(`${ROOT}android/variant.properties`, `appName=${chosen.name}\nappIdSuffix=${chosen.suffix}\n`);
console.log(`${chosen.name}, ${server}`);
