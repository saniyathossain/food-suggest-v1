import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/words_bn.dart';
import 'package:pathya/generated/words_en.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/state/phone.dart';

class Preferences {
  const Preferences({this.language = Language.bn, this.theme = ThemeMode.system});

  final Language language;
  final ThemeMode theme;
}

/// The reader's language and light or dark, kept on the phone. The first start is in Bangla.
class PreferencesKeeper extends Notifier<Preferences> {
  static const _language = 'language';
  static const _theme = 'theme';

  @override
  Preferences build() {
    final notes = ref.watch(phoneProvider).notes;
    return Preferences(
      language: Language.values.asNameMap()[notes[_language]] ?? Language.bn,
      theme: ThemeMode.values.asNameMap()[notes[_theme]] ?? ThemeMode.system,
    );
  }

  void speak(Language language) {
    state = Preferences(language: language, theme: state.theme);
    ref.read(phoneProvider).notes[_language] = language.name;
  }

  void wear(ThemeMode theme) {
    state = Preferences(language: state.language, theme: theme);
    ref.read(phoneProvider).notes[_theme] = theme.name;
  }
}

final preferencesProvider = NotifierProvider<PreferencesKeeper, Preferences>(PreferencesKeeper.new);

final languageProvider = Provider<Language>((ref) => ref.watch(preferencesProvider.select((chosen) => chosen.language)));

/// The words in the reader's language: `ref.watch(translateProvider)`.
final translateProvider = Provider<Translate>((ref) {
  final language = ref.watch(languageProvider);
  return translator(language.isBangla ? banglaWords : englishWords, language);
});
