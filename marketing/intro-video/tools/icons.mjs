// The app's own icons (Hugeicons free, MIT), kept as plain shapes in src/icons.json.
import { writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const load = createRequire(new URL('../../../codes/frontend/package.json', import.meta.url));
const all = load('@hugeicons/core-free-icons');
const names = { like: 'ThumbsUpIcon', easy: 'AlertCircleIcon', avoid: 'BanIcon', search: 'Search01Icon', moon: 'Moon02Icon', sun: 'Sun01Icon', bell: 'Notification02Icon', pill: 'Medicine02Icon', check: 'Tick02Icon', users: 'UserGroupIcon', chart: 'ChartLineData02Icon', book: 'BookOpen01Icon', heart: 'FavouriteIcon', flash: 'FlashIcon', drop: 'DropletIcon', fire: 'FireIcon', cook: 'ChefHatIcon', pot: 'Pot01Icon', clock: 'Clock01Icon', pin: 'Location01Icon', walk: 'WalkingIcon', sparkle: 'SparklesIcon', bowl: 'RiceBowl01Icon', calendar: 'Calendar03Icon', leaf: 'Leaf01Icon', scale: 'BodyWeightIcon', printer: 'PrinterIcon', phone: 'SmartPhone01Icon', laptop: 'LaptopIcon', offline: 'WifiOff01Icon' };
const found = Object.fromEntries(Object.entries(names).map(([name, key]) => [name, all[key]]).filter(([name, shape]) => shape || console.log('missing', name)));
writeFileSync('src/icons.json', JSON.stringify(found));
console.log(Object.keys(found).length, JSON.stringify(found.like).slice(0, 200));
