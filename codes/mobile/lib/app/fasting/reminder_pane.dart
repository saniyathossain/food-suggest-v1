import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';

/// Which moments this phone rings at. The phone is asked for its leave only when the first one is turned on.
class ReminderPane extends ConsumerStatefulWidget {
  const ReminderPane({super.key});

  @override
  ConsumerState<ReminderPane> createState() => _ReminderPaneState();
}

class _ReminderPaneState extends ConsumerState<ReminderPane> {
  bool _wasRefused = false;

  Future<void> _choose(ReminderChoice choice) async {
    final isAllowed = await ref.read(reminderChoiceProvider.notifier).choose(choice);
    if (!mounted) return;
    ref.invalidate(mayRingProvider);
    setState(() => _wasRefused = !isAllowed);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final choice = ref.watch(reminderChoiceProvider).value;
    if (choice == null) return const SizedBox.shrink();
    final mayRing = !choice.isOn || (ref.watch(mayRingProvider).value ?? true);
    final reminders = ref.watch(remindersProvider);
    String minutes(int count) => '${digits('$count', isBangla: look.language.isBangla)} ${translate('common.min')}';
    return Pane(
      title: translate('app.remind.title'),
      glyph: Glyphs.bell,
      lead: translate('app.remind.lead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Toggle(
            name: translate('app.remind.suhoor'),
            isOn: choice.suhoorLead > 0,
            onChanged: (isOn) => _choose(ReminderChoice(suhoorLead: isOn ? usualLead : 0, iftar: choice.iftar)),
          ),
          if (choice.suhoorLead > 0)
            Choices(
              options: {for (final lead in leads) lead: minutes(lead)},
              chosen: choice.suhoorLead,
              onChosen: (lead) => _choose(ReminderChoice(suhoorLead: lead, iftar: choice.iftar)),
            ),
          const Hairline(),
          Toggle(
            name: translate('app.remind.iftar'),
            isOn: choice.iftar,
            onChanged: (isOn) => _choose(ReminderChoice(suhoorLead: choice.suhoorLead, iftar: isOn)),
          ),
          if (_wasRefused || !mayRing) ...[
            Semantics(
              liveRegion: true,
              child: SignedWords(glyph: Glyphs.warning, words: translate('app.remind.blocked'), color: look.palette.limitInk),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: WordKey(
                words: translate('app.remind.settings'),
                glyph: Glyphs.bell,
                kind: KeyKind.soft,
                onPressed: () => unawaited(ref.read(bellProvider).openSettings()),
              ),
            ),
          ] else if (choice.isOn && reminders != null)
            SignedWords(
              glyph: Glyphs.bell,
              words: reminders.isEmpty
                  ? translate('app.remind.none', {'n': calendarDays})
                  : translate('app.remind.set', {'n': reminders.length, 'day': dayAndMonth(translate, reminders.last.day)}),
            ),
        ],
      ),
    );
  }
}
