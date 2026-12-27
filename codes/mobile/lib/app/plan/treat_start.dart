import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// Before a treat day runs: it is for adults, some see a doctor first, and everybody turns it on themselves.
class TreatStart extends ConsumerWidget {
  const TreatStart({required this.treat, required this.onStart, super.key});

  final TreatDayDto treat;
  final void Function({required bool asked}) onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final reasons = {for (final reason in treat.askFirst) reason.name ?? translate('account.pregnancyOptions.pregnant')}.join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        if (treat.needsBirthYear)
          SignedWords(glyph: Glyphs.person, words: translate('treat.age'), color: look.palette.foreground)
        else if (treat.askFirst.isNotEmpty) ...[
          SignedWords(glyph: Glyphs.doctor, words: translate('treat.askTitle'), color: look.palette.limitInk),
          Text(translate('treat.askLead', {'list': reasons}), style: look.body),
          WordKey(words: translate('treat.asked'), glyph: Glyphs.check, kind: KeyKind.soft, onPressed: () => onStart(asked: true)),
        ] else ...[
          Text(translate('treat.off'), style: look.body),
          // not every plan keeps medicines, so the app may not know: it is said to all
          Text(translate('treat.offAsk'), style: quiet),
          WordKey(words: translate('treat.turnOn'), glyph: Glyphs.treat, kind: KeyKind.soft, onPressed: () => onStart(asked: false)),
        ],
      ],
    );
  }
}
