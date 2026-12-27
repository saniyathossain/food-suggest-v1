import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/infra/awake.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';

/// Tests put a silent one here.
final awakeProvider = Provider<Awake>((ref) => const PhoneAwake());

/// The cooking timers, on this phone only and kept at every change: an app that was closed finds them again.
class TimerKeeper extends Notifier<List<CookTimer>> {
  static const _name = 'timers';

  /// until the next one ends
  Timer? _next;

  @override
  List<CookTimer> build() {
    ref.onDispose(() => _next?.cancel());
    final kept = ref.watch(phoneProvider).notes[_name];
    try {
      final timers = kept == null ? const <CookTimer>[] : readList(jsonDecode(kept), _name, CookTimer.read);
      final longAgo = DateTime.now().subtract(forgotten);
      final still = [
        for (final timer in timers)
          if (timer.until?.isAfter(longAgo) ?? true) timer,
      ];
      _wait(still);
      return still;
    } on ShapeError {
      return const [];
    }
  }

  /// Whoever shows a timer is told when it ends, not only every second.
  void _wait(List<CookTimer> timers) {
    _next?.cancel();
    final now = DateTime.now();
    final ends = [
      for (final timer in timers)
        if (timer.until case final until? when until.isAfter(now)) until,
    ]..sort();
    if (ends.isEmpty) return;
    _next = Timer(ends.first.difference(now), () {
      state = [...state];
      _wait(state);
    });
  }

  void _keep(List<CookTimer> timers) {
    state = timers;
    ref.read(phoneProvider).notes[_name] = jsonEncode(timers);
    _wait(timers);
  }

  void _change(int place, CookTimer Function(CookTimer timer) change) => _keep([for (final timer in state) timer.place == place ? change(timer) : timer]);

  /// The first one asks whether the phone may ring; without it the timer still counts on the page.
  Future<void> start({required Duration total, TimedRecipe? recipe, int? step, Duration more = Duration.zero}) async {
    final place = freePlaceOf(state);
    if (place == null) return;
    _keep([...state, CookTimer(place: place, recipe: recipe, step: step, total: total, until: DateTime.now().add(total), left: total, more: more)]);
    await ref.read(bellProvider).ask();
    if (ref.mounted) ref.invalidate(mayRingProvider);
  }

  void layAgain() => state = [...state];

  void pause(int place) => _change(place, (timer) => timer.pausedAt(DateTime.now()));

  void resume(int place) => _change(place, (timer) => timer.resumedAt(DateTime.now()));

  void addMinute(int place) => _change(place, (timer) => timer.longerAt(DateTime.now(), const Duration(minutes: 1)));

  void putAway(int place) => _keep([
    for (final timer in state)
      if (timer.place != place) timer,
  ]);
}

final timersProvider = NotifierProvider<TimerKeeper, List<CookTimer>>(TimerKeeper.new);

/// Lays out the ring of every timer with the phone, so that it also comes when the app is closed. It names the step and never the dish: what
/// somebody eats is nobody's business on a locked screen. Somebody has to listen to it as long as the app runs.
final timerRingerProvider = Provider<void>((ref) {
  final translate = ref.watch(translateProvider);
  ref.listen(timersProvider, fireImmediately: true, (before, timers) {
    if (before == null && timers.isEmpty) return;
    final now = DateTime.now();
    // one's own timer has no step: its length tells it apart
    String length(Duration total) {
      final (:word, :count) = spelled(total.inSeconds);
      return translate(word, {'n': count});
    }

    unawaited(
      ref.read(bellProvider).set(RingKind.timer, [
        for (final timer in timers)
          if (timer.until case final until? when until.isAfter(now))
            (
              id: timer.place,
              at: until,
              isDaily: false,
              title: translate('cook.bell'),
              body: timer.step == null ? length(timer.total) : translate('cook.stepName', {'n': timer.step! + 1}),
            ),
      ]),
    );
  });
});
