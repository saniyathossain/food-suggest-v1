/// fewer letters would find nearly everything
const leastLetters = 2;

final _space = RegExp(r'[\s-]+');

/// Whether every one of the typed [words] is somewhere in [text], in any order and any case.
bool isAbout(String text, String words) {
  final said = text.toLowerCase().replaceAll(_space, ' ');
  return words.toLowerCase().split(_space).where((word) => word.isNotEmpty).every(said.contains);
}
