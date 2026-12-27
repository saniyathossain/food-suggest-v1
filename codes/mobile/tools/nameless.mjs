// node tools/nameless.mjs, before a build. Flutter writes the address of its generated list of plugins into the app: a full path, so the
// name of whoever built it can be read there. A file inside a package is written as package:name/file instead, so the folder of that list is made one.
// Only .dart_tool/package_config.json changes; build.sh puts it back, and the next `pub get` writes it anew in any case.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const FILE = fileURLToPath(new URL('../.dart_tool/package_config.json', import.meta.url));
const NAME = 'pathya_plugins';

export function withPlugins(config) {
  const own = config.packages.find(({ name }) => name === 'pathya');
  const packages = config.packages.filter(({ name }) => name !== NAME);
  return { ...config, packages: [...packages, { name: NAME, rootUri: 'flutter_build/', packageUri: './', languageVersion: own.languageVersion }] };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  writeFileSync(FILE, `${JSON.stringify(withPlugins(JSON.parse(readFileSync(FILE, 'utf8'))), null, 2)}\n`);
}
