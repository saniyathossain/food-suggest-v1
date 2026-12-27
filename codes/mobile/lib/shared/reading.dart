/// Reads an answer of the API piece by piece. A piece of the wrong kind stops the reading with its place in the answer, so a screen never works
/// with half an answer.
class ShapeError implements Exception {
  const ShapeError(this.at, this.wanted);

  final String at;
  final String wanted;

  @override
  String toString() => 'ShapeError: $at is not $wanted';
}

String readText(Object? json, String at) => json is String ? json : throw ShapeError(at, 'a text');

num readNumber(Object? json, String at) => json is num ? json : throw ShapeError(at, 'a number');

int readWhole(Object? json, String at) => json is int ? json : throw ShapeError(at, 'a whole number');

bool readSwitch(Object? json, String at) => json is bool ? json : throw ShapeError(at, 'true or false');

Map<String, Object?> readObject(Object? json, String at) => json is Map<String, Object?> ? json : throw ShapeError(at, 'an object');

List<Item> readList<Item>(Object? json, String at, Item Function(Object? json, String at) read) {
  if (json is! List<Object?>) throw ShapeError(at, 'a list');
  return [for (final (index, item) in json.indexed) read(item, '$at[$index]')];
}

Map<String, Value> readMap<Value>(Object? json, String at, Value Function(Object? json, String at) read) => {
  for (final item in readObject(json, at).entries) item.key: read(item.value, '$at.${item.key}'),
};

Value? readMaybe<Value>(Object? json, Value Function(Object? json) read) => json == null ? null : read(json);

Object? writeMaybe<Value extends Object>(Value? value, Object? Function(Value value) write) => value == null ? null : write(value);
