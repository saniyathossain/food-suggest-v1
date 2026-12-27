import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/infra/bell.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';

/// Tests put a silent one here.
final bellProvider = Provider<Bell>((ref) => PhoneBell(onFailed: (what) => ref.read(loggerProvider).warning(what)));

/// What this phone reminds of. That somebody fasts is theirs alone, so it lies in the vault and goes at sign-out.
class ReminderKeeper extends AsyncNotifier<ReminderChoice> {
  static const _name = 'reminders';

  @override
  Future<ReminderChoice> build() async {
    ref.watch(sessionProvider.select((session) => session?.token));
    final kept = await ref.watch(phoneProvider).vault.read(_name);
    if (kept == null) return const ReminderChoice();
    try {
      return ReminderChoice.read(jsonDecode(kept), _name);
    } on ShapeError {
      return const ReminderChoice();
    }
  }

  /// False when the phone does not let the app ring; nothing is turned on then.
  Future<bool> choose(ReminderChoice choice) async {
    if (choice.isOn && !await ref.read(bellProvider).ask()) return false;
    if (!ref.mounted) return true;
    final token = ref.read(sessionProvider)?.token;
    state = AsyncData(choice);
    unawaited(ref.read(phoneProvider).vault.write(_name, jsonEncode(choice.toJson()), isWanted: () => ref.read(sessionProvider)?.token == token));
    return true;
  }
}

final reminderChoiceProvider = AsyncNotifierProvider<ReminderKeeper, ReminderChoice>(ReminderKeeper.new);

/// asked anew when somebody comes back from the phone's settings
final mayRingProvider = FutureProvider.autoDispose<bool>((ref) => ref.watch(bellProvider).mayRing());

/// The reminders of the coming days; null while it is not known which they are.
final remindersProvider = Provider.autoDispose<List<Reminder>?>((ref) {
  final choice = ref.watch(reminderChoiceProvider).value;
  if (choice == null || !choice.isOn) return choice == null ? null : const [];
  if (!ref.watch(settingsProvider.select((settings) => settings.hasReminders))) return const [];
  ref.watch(todayProvider);
  final calendar = ref.watch(calendarProvider).value;
  final kept = ref.watch(fastingChoiceProvider).value?.fasts;
  if (calendar == null || kept == null) return null;
  return remindersOf(calendar.days, fastsOf(calendar, kept), choice, instantOf(ref.read(minuteProvider)));
});

/// Keeps the phone's bell in step with [remindersProvider]: at every start, on every new day, and whenever the choice, the place or the language
/// changes. Somebody has to listen to it as long as the app runs.
final ringerProvider = Provider<void>((ref) {
  final translate = ref.watch(translateProvider);
  final isBangla = ref.watch(languageProvider).isBangla;
  ref.listen(remindersProvider, fireImmediately: true, (_, reminders) {
    if (reminders == null) return;
    final rings = [
      for (final (id, reminder) in reminders.indexed)
        (
          id: id,
          at: reminder.at,
          isDaily: false,
          title: translate('app.remind.bell'),
          body: translate(reminder.isSuhoor ? 'app.remind.until' : 'app.remind.now', {'time': clock(reminder.time, isBangla: isBangla)}),
        ),
    ];
    unawaited(ref.read(bellProvider).set(RingKind.meal, rings));
  });
});
