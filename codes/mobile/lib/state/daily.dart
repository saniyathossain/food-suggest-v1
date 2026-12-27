import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/session.dart';

/// The times of the day at which this phone reminds of whatever somebody set them for, in minutes since midnight. That there are any may tell of a
/// medicine, so they lie in the vault, go at sign-out, and are never sent anywhere.
class DailyKeeper extends AsyncNotifier<List<int>> {
  static const _name = 'daily';

  @override
  Future<List<int>> build() async {
    ref.watch(sessionProvider.select((session) => session?.token));
    final kept = await ref.watch(phoneProvider).vault.read(_name);
    if (kept == null) return const [];
    try {
      return readDaily(jsonDecode(kept), _name);
    } on ShapeError {
      return const [];
    } on FormatException {
      return const [];
    }
  }

  void _keep(List<int> times) {
    final token = ref.read(sessionProvider)?.token;
    state = AsyncData(times);
    unawaited(ref.read(phoneProvider).vault.write(_name, jsonEncode(times), isWanted: () => ref.read(sessionProvider)?.token == token));
  }

  /// False when the phone does not let the app ring; the time is not kept then.
  Future<bool> add(int time) async {
    if (!await ref.read(bellProvider).ask()) return false;
    if (ref.mounted) _keep(readDaily([...?state.value, time], _name));
    return true;
  }

  void remove(int time) => _keep([
    for (final kept in state.value ?? const <int>[])
      if (kept != time) kept,
  ]);
}

final dailyProvider = AsyncNotifierProvider<DailyKeeper, List<int>>(DailyKeeper.new);

/// Lays the daily reminders out with the phone at every start and whenever a time or the language changes. The message says that somebody set it and
/// nothing else. Somebody has to listen to it as long as the app runs.
final dailyRingerProvider = Provider<void>((ref) {
  final translate = ref.watch(translateProvider);
  final isBangla = ref.watch(languageProvider).isBangla;
  ref.listen(dailyProvider, fireImmediately: true, (_, kept) {
    final times = kept.value;
    if (times == null || kept.isLoading) return;
    final now = DateTime.now();
    unawaited(
      ref.read(bellProvider).set(RingKind.daily, [
        for (final (id, time) in times.indexed)
          (
            id: id,
            at: nextAt(time, now),
            isDaily: true,
            title: translate('app.daily.bell'),
            body: translate('app.remind.now', {'time': clock(timeOf(time), isBangla: isBangla)}),
          ),
      ]),
    );
  });
});
