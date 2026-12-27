// node --test tools/
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { DEBUG_MARK, problemsOf, secretsIn } from './check-bundle.mjs';
import { problemsIn } from './check-source.mjs';
import { argb, pairOf } from './colours.mjs';
import { aliasesOf, listOf } from './icons.mjs';
import { withPlugins } from './nameless.mjs';
import { problemsOfManifest, problemsOfPlist } from './permissions.mjs';
import { closure, dartOf, parseType } from './types.mjs';

const made = (...sources) => {
  const all = new Map(sources.map((source) => { const found = parseType(source, 'test'); return [found.name, found]; }));
  return { all, text: dartOf([...all.values()], all).join('\n') };
};
const WORDS = new Set(['nav.plan']);
const why = (file, source) => problemsIn(file, source, WORDS).map(([, reason]) => reason);

test('a shape becomes a class: names, empty values, lists, notes', () => {
  const { text } = made('/** one food */\nexport type A = { slug: string, in_season: boolean, gi: number | null,\n/** its form */\nform?: string, tags: Array<string>, };');
  assert.match(text, /\/\/\/ one food\nclass A/);
  assert.match(text, /required this\.inSeason, this\.gi, this\.form, required this\.tags/);
  assert.match(text, /final num\? gi;/);
  assert.match(text, /\/\/\/ its form\n {2}final String\? form;/);
  assert.match(text, /'in_season': inSeason/);
});

test('a closed list becomes an enum that survives a value it does not know', () => {
  const { text } = made('export type V = "avoid" | "in" | "16_8";');
  assert.match(text, /avoid\('avoid'\),\n {2}inValue\('in'\),\n {2}n168\('16_8'\)/);
  assert.match(text, /return unknown;/);
});

test('a dollar or a quote in a word stays a word in Dart', () => {
  assert.match(made('export type V = "a$b" | "c";').text, /'a\\\$b'/);
});

test('a form nobody has seen stops the run', () => {
  assert.throws(() => parseType('export type A = { kind: string } | { other: string };', 'test'), /different shapes/);
  assert.throws(() => parseType('export type A = { pair: [string, number] };', 'test'), /tuple/);
});

test('only the wanted types and what they are made of are written', () => {
  const { all } = made('export type A = { b: B };', 'export type B = { x: string };', 'export type C = { x: string };');
  assert.deepEqual(closure(all, ['A']).map((item) => item.name), ['A', 'B']);
  assert.throws(() => closure(all, ['Gone']), /no generated type Gone/);
});

test('the source rules see what they should, and nothing in good code', () => {
  assert.deepEqual(why('lib/app/plan.dart', "import 'package:pathya/kit/pane.dart';\nfinal title = translate('nav.plan');"), []);
  assert.match(why('lib/kit/a.dart', "import 'package:pathya/app/plan.dart';")[0], /kit may not import app/);
  assert.match(why('lib/app/a.dart', "Text(t('nav.plan'))")[0], /never `t`/);
  assert.match(why('lib/app/a.dart', "translate('nav.gone')")[0], /no word is called nav\.gone/);
  assert.match(why('lib/app/a.dart', 'final x = Color(0xFF000000);')[0], /colours/);
  assert.match(why('lib/app/a.dart', "import 'package:http/http.dart';")[0], /network/);
  assert.match(why('lib/app/a.dart', "Text('আজ')")[0], /language files/);
  assert.match(why('lib/app/a.dart', "print('x');")[0], /logger/);
  assert.deepEqual(why('lib/app/a.dart', "final at = list('x'); part('b');"), []);
});

test('the bundle check finds a secret in either form, a home path, and misplaced debug tools', () => {
  const secrets = secretsIn('APP_NAME=Pathya\nDB_PASSWORD="long-enough-1"\nAPP_KEY=short\n');
  assert.deepEqual(secrets, [['DB_PASSWORD', 'long-enough-1']]);
  const look = (variant, text, encoding = 'utf8') => problemsOf({ variant, secrets, home: '/Users/someone', files: [{ name: 'libapp.so', bytes: Buffer.from(text, encoding) }] });
  assert.deepEqual(look('production', 'nothing to see'), []);
  assert.deepEqual(look('production', 'x long-enough-1 y'), ['the value of DB_PASSWORD is in the app']);
  assert.deepEqual(look('production', 'x long-enough-1 y', 'utf16le'), ['the value of DB_PASSWORD is in the app']);
  assert.deepEqual(look('production', '/Users/someone/app'), ['a path of this machine is in the app']);
  assert.deepEqual(look('production', DEBUG_MARK), ['the debug tools are in the app']);
  assert.deepEqual(look('debug', 'nothing'), ['the debug tools are missing']);
  assert.deepEqual(problemsOf({ variant: 'production', secrets: [], home: '/x', files: [{ name: 'a/app.symbols', bytes: Buffer.from('') }] }), ['a/app.symbols does not belong in an app']);
});

test('a permission that is not on the list, plain http and an open door are found', () => {
  assert.deepEqual(problemsOfPlist({ NSFaceIDUsageDescription: 'x' }), []);
  assert.deepEqual(problemsOfPlist({ NSLocalNetworkUsageDescription: 'x' }, 'debug'), []);
  assert.equal(problemsOfPlist({ NSLocalNetworkUsageDescription: 'x' }).length, 1);
  assert.equal(problemsOfPlist({ NSCameraUsageDescription: 'x', NSAppTransportSecurity: {}, CFBundleURLTypes: [], UIBackgroundModes: ['fetch'], UIFileSharingEnabled: true }).length, 5);
  const good = '<uses-permission android:name="android.permission.INTERNET" /><application android:allowBackup="false" android:usesCleartextTraffic="false"><activity android:exported="true"/></application>';
  assert.deepEqual(problemsOfManifest(good), []);
  assert.match(problemsOfManifest(good.replace('INTERNET', 'CAMERA'))[0], /CAMERA is not on the list/);
  assert.equal(problemsOfManifest(good.replaceAll('"false"', '"true"')).length, 2);
  assert.match(problemsOfManifest(`${good}<receiver android:exported="true"/>`)[0], /first page/);
});

test('a colour of the web becomes the same colour in Dart', () => {
  assert.equal(argb('#16a34a'), '0xFF16A34A');
  assert.equal(argb('rgb(255 255 255 / 0.5)'), '0x80FFFFFF');
  assert.equal(argb('oklch(1 0 0 / 0.5)'), '0x80FFFFFF');
  assert.equal(argb('oklch(0.628 0.2577 29.23)'), '0xFFFF0000');
  const css = '  --a: light-dark(#ffffff, oklch(0 0 0));\n  --b: var(--a);\n  --c: light-dark(oklch(1 0 0), #000000);\n';
  assert.deepEqual(['a', 'b', 'c'].map((name) => pairOf(css, name)), Array(3).fill(['0xFFFFFFFF', '0xFF000000']));
  assert.throws(() => argb('color-mix(in oklab, red, blue)'), /not known/);
});

test('the icons the database names are read from the web app\'s own list', () => {
  const aliases = aliasesOf("export const Zap = /* @__PURE__ */ icon(FlashIcon, 'Zap');\nexport const Moon = animated(Moon02Icon, 'Moon', () => null);");
  const source = "const LIST: Record<string, AppIcon> = {\n  'cigarette-off': /* @__PURE__ */ icon(CigaretteOffIcon, 'cigarette-off'),\n  zap: Zap,\n  night: Moon,\n};";
  assert.deepEqual(listOf(source, 'LIST', aliases), { 'cigarette-off': 'CigaretteOffIcon', zap: 'FlashIcon', night: 'Moon02Icon' });
  assert.throws(() => listOf(source, 'LIST', {}), /which icon is Zap/);
});

test('the plugin list gets a package name, once, and the other packages stay', () => {
  const config = { configVersion: 2, packages: [{ name: 'pathya', rootUri: '../', packageUri: 'lib/', languageVersion: '3.14' }] };
  const named = withPlugins(withPlugins(config));
  assert.deepEqual(named.packages.map(({ name }) => name), ['pathya', 'pathya_plugins']);
  assert.equal(named.packages[1].rootUri, 'flutter_build/');
});
