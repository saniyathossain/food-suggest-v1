import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/language.dart';

typedef Translate = String Function(String key, [Object? values]);

final _gap = RegExp(r'\{(\w+)\}');

/// Fills `{name}` from a map and `{0}` from a list, by the rules of the web app (lib/i18n.ts): by name a text stays as it is and a number takes
/// the digits of the language; by place everything takes them. A gap nobody fills stays visible.
String fill(String text, Object? values, {required bool isBangla}) {
  final isNamed = values is Map<String, Object?>;
  final known = switch (values) {
    final Map<String, Object?> named => named,
    final List<Object?> placed => {for (final (index, value) in placed.indexed) '$index': value},
    _ => const <String, Object?>{},
  };
  return text.replaceAllMapped(_gap, (found) {
    final name = found[1]!;
    if (!known.containsKey(name)) return found[0]!;
    final value = known[name];
    final written = '${value ?? ''}';
    return isNamed && value is! num ? written : digits(written, isBangla: isBangla);
  });
}

/// The function the screens call: `translate('nav.foods')`, `translate('foods.results', [12])`.
Translate translator(Map<String, String> words, Language language) => (key, [values]) {
  final text = words[key] ?? key;
  return values == null ? text : fill(text, values, isBangla: language.isBangla);
};
