// The web app's icons (Hugeicons free, MIT) as SVG texts. ICONS are the ones our own pages name; the ones the database names (food groups,
// conditions, verdicts) are read from the web's own list (components/icons/names.tsx), so both apps show the same sign for the same thing.
import { existsSync, readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const ICONS = { home: 'Home01Icon', search: 'Search01Icon', recipes: 'ChefHatIcon', more: 'LayoutGridIcon', sun: 'Sun01Icon', moon: 'Moon02Icon', screen: 'SmartphoneIcon',
  back: 'ArrowLeft01Icon', arrowLeft: 'ArrowLeft02Icon', next: 'ArrowRight01Icon', close: 'Cancel01Icon', remove: 'Delete02Icon', flash: 'FlashIcon', language: 'LanguageSkillIcon', season: 'Leaf01Icon',
  clock: 'Clock01Icon', people: 'UserMultipleIcon', energy: 'FireIcon', video: 'PlayCircleIcon', lost: 'WifiDisconnected01Icon', nothing: 'SearchRemoveIcon', retry: 'Refresh01Icon',
  calls: 'CloudDownloadIcon', speed: 'DashboardSpeed01Icon', logs: 'Menu01Icon', phone: 'SmartPhone01Icon', copy: 'Copy01Icon', server: 'ServerStack01Icon', hide: 'ViewOffIcon', check: 'CheckmarkCircle02Icon',
  warning: 'Alert02Icon', health: 'HeartPulseIcon', play: 'PlayIcon', pause: 'PauseIcon', sunrise: 'SunriseIcon', sunset: 'SunsetIcon',
  plan: 'Calendar03Icon', person: 'UserIcon', leave: 'Logout01Icon', show: 'ViewIcon', doctor: 'StethoscopeIcon', pill: 'PillIcon', treat: 'BirthdayCakeIcon', down: 'ArrowDown01Icon',
  tick: 'Tick02Icon', source: 'BookOpen01Icon', news: 'InformationCircleIcon', swap: 'ArrowDataTransferHorizontalIcon', shuffle: 'ShuffleIcon',
  water: 'GlassWaterIcon', bell: 'Notification03Icon', add: 'PlusSignIcon', place: 'Location01Icon', meals: 'Dish01Icon',
  lock: 'SquareLock01Icon', info: 'InformationCircleIcon', foods: 'OrganicFoodIcon', cutlery: 'SpoonAndForkIcon', pot: 'CookingPotIcon', idea: 'BulbIcon', list: 'CheckListIcon', calculator: 'Calculator01Icon',
  rise: 'ChartIncreaseIcon', pie: 'PieChartIcon', timer: 'Timer01Icon', minus: 'MinusSignIcon', footsteps: 'FootprintsIcon', body: 'BodyWeightIcon', allergy: 'EggOffIcon', devices: 'LaptopPhoneSyncIcon',
  note: 'Note01Icon', good: 'ThumbsUpIcon', drop: 'DropletIcon', serverOff: 'ServerOffIcon', cloudOff: 'CloudOffIcon', edit: 'PencilEdit01Icon', spoon: 'SpoonIcon', family: 'UserGroupIcon' };
/** a map of names.tsx, its name in Dart, and what an unknown name gets */
const LISTS = [['REGISTRY', 'conditionGlyphs', 'CircleIcon'], ['CATEGORIES', 'groupGlyphs', 'CarrotIcon'], ['VERDICTS', 'verdictGlyphs', 'CircleIcon'], ['MEALS', 'mealGlyphs', 'SpoonAndForkIcon'], ['KINDS', 'kindGlyphs', 'SpoonAndForkIcon']];

const attribute = (name) => name.replace(/[A-Z]/g, (letter) => `-${letter.toLowerCase()}`);
const drawn = (shapes) => shapes.map(([tag, { key, ...attrs }]) => `<${tag} ${Object.entries(attrs).map(([name, value]) => `${attribute(name)}="${String(value).replace('currentColor', '#000')}"`).join(' ')}/>`).join('');

/** { GlassWater: 'GlassWaterIcon', … }: the web's own names for the icons it shares between its files */
export function aliasesOf(source) {
  return Object.fromEntries([...source.matchAll(/export const (\w+) = .*?\b(?:icon|animated)\((\w+),/g)].map(([, word, name]) => [word, name]));
}

/** { grains: 'RiceBowl01Icon', … } out of one map of names.tsx */
export function listOf(source, list, aliases) {
  const body = new RegExp(`const ${list}[^=]*= \\{([\\s\\S]*?)\\n\\};`).exec(source)?.[1];
  if (!body) throw new Error(`names.tsx has no list ${list}`);
  return Object.fromEntries([...body.matchAll(/^\s+'?([\w-]+)'?: (?:.*?icon\((\w+),.*|(\w+)),$/gm)].map(([, slug, name, alias]) => {
    if (!name && !aliases[alias]) throw new Error(`${list}: which icon is ${alias}?`);
    return [slug, name ?? aliases[alias]];
  }));
}

/** null when the web app's packages are not installed here: the file already written stays. */
export async function iconsOf(webRoot) {
  const entry = `${webRoot}node_modules/@hugeicons/core-free-icons/dist/esm/index.js`;
  if (!existsSync(entry)) return null;
  const all = await import(pathToFileURL(entry));
  const read = (file) => readFileSync(`${webRoot}src/components/icons/${file}.tsx`, 'utf8');
  const aliases = { ...aliasesOf(read('index')), ...aliasesOf(read('page')) };
  const names = read('names');
  const used = new Map();
  const svg = (name) => {
    if (!all[name]) throw new Error(`Hugeicons has no ${name}`);
    const word = `_${name[0].toLowerCase()}${name.slice(1)}`;
    used.set(word, `const ${word} =\n    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke-width="1.75">${drawn(all[name])}</svg>';`);
    return word;
  };
  const own = Object.entries(ICONS).map(([word, name]) => `  static const ${word} = ${svg(name)};`);
  const lists = LISTS.map(([list, dart, unknown]) => `/// an unknown name gets \`${dart}['']\`\nconst ${dart} = {\n${Object.entries({ '': unknown, ...listOf(names, list, aliases) }).map(([slug, name]) => `  '${slug}': ${svg(name)},`).join('\n')}\n};`);
  return `/// the icons of the web app, drawn by kit/glyph.dart\nabstract final class Glyphs {\n${own.join('\n')}\n}\n\n${lists.join('\n\n')}\n\n${[...used.values()].join('\n')}\n`;
}
