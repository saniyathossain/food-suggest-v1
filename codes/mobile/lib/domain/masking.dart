/// What must not be seen in the debug tools or the log: secrets always, health unless the person holding the phone asks to see it.
final _secret = RegExp(r'^pass$|password|secret|token|authorization|cookie|session|api[-_]?key', caseSensitive: false);
final _health = RegExp(
  r'condition|medicine|medication|allerg|(?:^|_)labs?(?:_|$)|bmi|weight|height|glucose|pressure|pregnan|birth|gender|phone|email',
  caseSensitive: false,
);

const mask = '[masked]';

Object? masked(Object? value, {bool showsHealth = false}) => switch (value) {
  final List<Object?> items => [for (final item in items) masked(item, showsHealth: showsHealth)],
  final Map<String, Object?> map => {
    for (final entry in map.entries) entry.key: _isHidden(entry.key, showsHealth) ? mask : masked(entry.value, showsHealth: showsHealth),
  },
  _ => value,
};

bool isSecret(String key) => _secret.hasMatch(key);

bool _isHidden(String key, bool showsHealth) => isSecret(key) || (!showsHealth && _health.hasMatch(key));
