/// fewer letters would find nearly everything on the server; what the phone holds is looked through from the first letter
const leastLetters = 2;

final _space = RegExp(r'[\s-]+');

/// Whether every one of the typed [words] is somewhere in [text], in any order and any case.
bool isAbout(String text, String words) {
  final said = text.toLowerCase().replaceAll(_space, ' ');
  return words.toLowerCase().split(_space).where((word) => word.isNotEmpty).every(said.contains);
}

/// How well [name] answers the typed [words]: 0 begins with them, 1 has a word that begins with them, 2 has them somewhere.
int rankOf(String name, String words) {
  final said = name.toLowerCase();
  final asked = words.toLowerCase().trim();
  if (said.startsWith(asked)) return 0;
  return said.split(_space).any((word) => word.startsWith(asked)) ? 1 : 2;
}

/// Those that are about the words, the closest first; equally close ones keep their order.
List<Item> closest<Item>(Iterable<Item> all, String words, {required String Function(Item item) nameOf, String Function(Item item)? alsoOf}) {
  final found = [
    for (final (at, item) in all.indexed)
      if (isAbout('${nameOf(item)} ${alsoOf?.call(item) ?? ''}', words)) (rankOf(nameOf(item), words), at, item),
  ]..sort((left, right) => left.$1 == right.$1 ? left.$2.compareTo(right.$2) : left.$1.compareTo(right.$1));
  return [for (final (_, _, item) in found) item];
}
