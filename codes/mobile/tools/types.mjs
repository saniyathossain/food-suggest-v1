// Reads the types that ts-rs writes from the Rust DTOs and enums (codes/frontend/src/generated) and turns them into Dart.
// Only the forms ts-rs uses are known; anything else stops the run, so a new form is never guessed at.

const RESERVED = new Set(['abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch', 'class', 'const', 'continue', 'default', 'do', 'dynamic', 'else', 'enum',
  'export', 'extends', 'external', 'factory', 'false', 'final', 'finally', 'for', 'get', 'if', 'implements', 'import', 'in', 'index', 'interface', 'is', 'late', 'library',
  'mixin', 'name', 'new', 'null', 'operator', 'part', 'required', 'rethrow', 'return', 'set', 'static', 'super', 'switch', 'this', 'throw', 'true', 'try', 'typedef',
  'unknown', 'values', 'var', 'void', 'while', 'with', 'yield']);
const FIELD_RESERVED = new Set([...RESERVED].filter((word) => !['index', 'name', 'unknown', 'values'].includes(word)));

const ENUM_RESERVED = new Set([...RESERVED, 'read', 'wire']);
const camel = (wire) => {
  const word = wire.replace(/[^A-Za-z0-9]+(.)?/g, (_, next) => (next ?? '').toUpperCase());
  return /^\d/.test(word) ? `n${word}` : word.charAt(0).toLowerCase() + word.slice(1);
};
const safe = (word, reserved) => (reserved.has(word) ? `${word}Value` : word);
const quoted = (text) => `'${text.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\$/g, '\\$').replace(/\n/g, '\\n')}'`;

function tokensOf(source, file) {
  const known = /\s+|\/\*\*?([\s\S]*?)\*\/|\/\/[^\n]*|"((?:[^"\\]|\\.)*)"|([A-Za-z_][A-Za-z0-9_]*)|([{}<>[\]|:;,=?])/gy;
  const tokens = [];
  let at = 0;
  while (at < source.length) {
    known.lastIndex = at;
    const found = known.exec(source);
    if (!found) throw new Error(`${file}: cannot read "${source.slice(at, at + 30)}"`);
    at = known.lastIndex;
    if (found[1] !== undefined) tokens.push({ kind: 'note', text: found[1].split('\n').map((line) => line.replace(/^\s*\*?\s?/, '').trim()).filter(Boolean).join(' ') });
    else if (found[2] !== undefined) tokens.push({ kind: 'text', text: JSON.parse(`"${found[2]}"`) });
    else if (found[3] !== undefined) tokens.push({ kind: 'word', text: found[3] });
    else if (found[4] !== undefined) tokens.push({ kind: 'sign', text: found[4] });
  }
  return tokens;
}

/** One file of ts-rs: { name, params, note, type }. */
export function parseType(source, file) {
  const tokens = tokensOf(source, file).filter((token, index, all) => token.kind !== 'note' || all[index + 1]?.kind !== 'note');
  let at = 0;
  const stop = (why) => { throw new Error(`${file}: ${why} near "${tokens.slice(at, at + 5).map((token) => token.text).join(' ')}"`); };
  const is = (text) => tokens[at]?.kind !== 'note' && tokens[at]?.kind !== 'text' && tokens[at]?.text === text;
  const take = (text) => (is(text) ? (at += 1, true) : false);
  const need = (text) => take(text) || stop(`"${text}" expected`);
  const word = () => (tokens[at]?.kind === 'word' ? tokens[at++].text : stop('a word expected'));
  const note = () => (tokens[at]?.kind === 'note' ? tokens[at++].text : '');

  function object() {
    if (take('[')) {
      word(); need('in'); const key = word(); need(']'); take('?'); need(':');
      if (key !== 'string') stop('a map must have text keys');
      const value = union();
      need('}');
      return { kind: 'map', value };
    }
    const fields = [];
    while (!is('}')) {
      const said = note();
      if (is('}')) break;
      const wire = tokens[at]?.kind === 'text' ? tokens[at++].text : word();
      const isOptional = take('?');
      need(':');
      const type = union();
      fields.push({ wire, note: said, type: isOptional ? { ...type, isNullable: true } : type });
      take(',') || take(';');
    }
    need('}');
    return { kind: 'object', fields };
  }

  function single() {
    if (tokens[at]?.kind === 'text') return { kind: 'literal', text: tokens[at++].text };
    if (take('{')) return object();
    if (take('[')) {
      const items = [union()];
      while (take(',')) if (!is(']')) items.push(union());
      need(']');
      if (items.some((item) => JSON.stringify(item) !== JSON.stringify(items[0]))) stop('a tuple of different things is not known');
      return { kind: 'list', item: items[0] };
    }
    const name = word();
    if (['string', 'number', 'boolean', 'bigint', 'unknown'].includes(name)) return { kind: name };
    if (name === 'null') return { kind: 'null' };
    if (name === 'Record') { need('<'); word(); need(','); const value = union(); need('>'); return { kind: 'map', value }; }
    if (!take('<')) return { kind: 'ref', name, args: [] };
    const args = [union()];
    while (take(',')) args.push(union());
    need('>');
    return name === 'Array' ? { kind: 'list', item: args[0] } : { kind: 'ref', name, args };
  }

  function union() {
    note();
    take('|');
    const parts = [single()];
    while (take('|')) parts.push(single());
    const real = parts.filter((part) => part.kind !== 'null');
    const isNullable = real.length < parts.length;
    if (real.length > 1 && real.every((part) => part.kind === 'literal')) return { kind: 'enum', values: real.map((part) => part.text), isNullable };
    if (real.length !== 1) stop('a choice between different shapes is not known');
    return { ...real[0], isNullable: isNullable || Boolean(real[0].isNullable) };
  }

  let said = '';
  while (!is('export')) {
    if (tokens[at]?.kind === 'note') { said = note(); continue; }
    if (is('import')) { while (!take(';')) at += 1; continue; }
    stop('only imports and one exported type are known');
  }
  need('export'); need('type');
  const name = word();
  const params = [];
  if (take('<')) { do params.push(word()); while (take(',')); need('>'); }
  need('=');
  const type = union();
  take(';');
  if (at < tokens.length) stop('something is left over');
  return { name, params, note: said, type: type.kind === 'literal' ? { kind: 'enum', values: [type.text], isNullable: false } : type };
}

function refsOf(type, out) {
  if (type.kind === 'ref') { out.add(type.name); type.args.forEach((arg) => refsOf(arg, out)); }
  if (type.kind === 'list') refsOf(type.item, out);
  if (type.kind === 'map') refsOf(type.value, out);
  if (type.kind === 'object') type.fields.forEach((field) => refsOf(field.type, out));
  return out;
}

/** The wanted types and everything they are made of, in a steady order. */
export function closure(all, roots) {
  const seen = new Set();
  const waiting = [...roots];
  while (waiting.length > 0) {
    const name = waiting.pop();
    if (seen.has(name)) continue;
    const found = all.get(name);
    if (!found) throw new Error(`no generated type ${name}`);
    seen.add(name);
    refsOf(found.type, new Set()).forEach((other) => { if (!found.params.includes(other)) waiting.push(other); });
  }
  return [...seen].sort().map((name) => all.get(name));
}

const doc = (text, indent = '') => (text ? `${text.match(/.{1,130}(?:\s|$)/g).map((line) => `${indent}/// ${line.trim()}\n`).join('')}` : '');

function enumOf({ name, note, type }) {
  const used = new Set();
  const rows = type.values.map((wire) => {
    // an enum has a `read` of its own
    const word = safe(camel(wire), ENUM_RESERVED);
    if (used.has(word)) throw new Error(`${name}: two values are both called ${word}`);
    used.add(word);
    return `  ${word}(${quoted(wire)})`;
  });
  return `${doc(note)}enum ${name} {\n${rows.join(',\n')},

  /// a value this version of the app does not know yet
  unknown('');

  const ${name}(this.wire);

  /// the word the API uses
  final String wire;

  static ${name} read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}\n`;
}

function classesOf(entry, all) {
  const extra = [];
  const isEnum = (name) => all.get(name)?.type.kind === 'enum';
  const dart = (type) => {
    const plain = {
      string: () => 'String', number: () => 'num', bigint: () => 'int', boolean: () => 'bool', unknown: () => 'Object?', list: () => `List<${dart(type.item)}>`, map: () => `Map<String, ${dart(type.value)}>`,
      ref: () => (type.args.length > 0 ? `${type.name}<${type.args.map(dart).join(', ')}>` : type.name),
      object: () => type.called, enum: () => type.called,
    }[type.kind]();
    return type.isNullable && type.kind !== 'unknown' ? `${plain}?` : plain;
  };
  const read = (type, json, at) => {
    if (type.isNullable) return `readMaybe(${json}, (json) => ${read({ ...type, isNullable: false }, 'json', at)})`;
    if (type.kind === 'string') return `readText(${json}, ${at})`;
    if (type.kind === 'number') return `readNumber(${json}, ${at})`;
    if (type.kind === 'bigint') return `readWhole(${json}, ${at})`;
    if (type.kind === 'boolean') return `readSwitch(${json}, ${at})`;
    if (type.kind === 'unknown') return json;
    if (type.kind === 'list') return `readList(${json}, ${at}, (json, at) => ${read(type.item, 'json', 'at')})`;
    if (type.kind === 'map') return `readMap(${json}, ${at}, (json, at) => ${read(type.value, 'json', 'at')})`;
    if (type.kind === 'ref' && entry.params.includes(type.name)) return `read${type.name}(${json}, ${at})`;
    const more = (type.args ?? []).map((arg) => `, (json, at) => ${read(arg, 'json', 'at')}`).join('');
    return `${type.called ?? type.name}.read(${json}, ${at}${more})`;
  };
  const write = (type, value) => {
    if (type.isNullable) { const inner = write({ ...type, isNullable: false }, 'value'); return inner === 'value' ? value : `writeMaybe(${value}, (value) => ${inner})`; }
    if (type.kind === 'list') { const inner = write(type.item, 'item'); return inner === 'item' ? value : `[for (final item in ${value}) ${inner}]`; }
    if (type.kind === 'map') { const inner = write(type.value, 'item.value'); return inner === 'item.value' ? value : `{for (final item in ${value}.entries) item.key: ${inner}}`; }
    if (type.kind === 'enum' || (type.kind === 'ref' && isEnum(type.name))) return `${value}.wire`;
    if (type.kind === 'object' || type.kind === 'ref') return `${value}.toJson()`;
    return value;
  };
  // a shape written inside another gets a name of its own: FoodDto + "macros" = FoodDtoMacros
  const named = (type, called) => {
    if (type.kind === 'object') { extra.push({ name: called, params: [], note: '', type }); return { ...type, called }; }
    if (type.kind === 'enum') { extra.push({ name: called, params: [], note: '', type }); return { ...type, called }; }
    if (type.kind === 'list') return { ...type, item: named(type.item, called) };
    if (type.kind === 'map') return { ...type, value: named(type.value, called) };
    return type;
  };
  const upper = (word) => word.charAt(0).toUpperCase() + word.slice(1);
  const { name, params, note, type } = entry;
  const generic = params.length > 0 ? `<${params.join(', ')}>` : '';
  const readers = params.map((param) => `, ${param} Function(Object? json, String at) read${param}`).join('');
  const fields = type.fields.map((field) => ({ ...field, word: safe(camel(field.wire), FIELD_RESERVED), type: named(field.type, `${name}${upper(camel(field.wire))}`) }));
  const isEmpty = fields.length === 0;
  const body = `${doc(note)}class ${name}${generic} {
  const ${name}(${isEmpty ? '' : `{${fields.map((field) => `${field.type.isNullable ? '' : 'required '}this.${field.word}`).join(', ')}}`});

  static ${name}${generic} read${generic}(Object? json, String at${readers}) {
${isEmpty ? `    readObject(json, at);\n    return const ${name}();` : `    final map = readObject(json, at);
    return ${name}${generic}(
${fields.map((field) => `      ${field.word}: ${read(field.type, `map[${quoted(field.wire)}]`, `'$at.${field.wire}'`)},`).join('\n')}
    );`}
  }

${fields.map((field) => `${doc(field.note, '  ')}  final ${dart(field.type)} ${field.word};`).join('\n')}
${params.length > 0 ? '' : `
  Map<String, Object?> toJson() => {
${fields.map((field) => `    ${quoted(field.wire)}: ${write(field.type, field.word)},`).join('\n')}
  };
`}}\n`;
  return [body, ...extra.flatMap((item) => (item.type.kind === 'enum' ? [enumOf(item)] : classesOf(item, all)))];
}

export function dartOf(entries, all) {
  return entries.flatMap((entry) => {
    if (entry.type.kind === 'enum') return [enumOf(entry)];
    if (entry.type.kind === 'object') return classesOf(entry, all);
    throw new Error(`${entry.name}: neither a shape nor a closed list`);
  });
}

export const dartText = quoted;
