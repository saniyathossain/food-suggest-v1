import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/daily.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/lock.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/timers.dart';
import 'package:pathya/state/waiting.dart';

/// Lets the app rest while nobody looks at it, and asks again for what may have changed when somebody comes back after a while.
class ComingBack extends ConsumerStatefulWidget {
  const ComingBack({required this.child, this.now = DateTime.now, super.key});

  final Widget child;
  final DateTime Function() now;

  static const aWhile = Duration(minutes: 10);

  /// a person's own things may meanwhile have changed on the website
  static const aMoment = Duration(seconds: 30);

  @override
  ConsumerState<ComingBack> createState() => _ComingBackState();
}

class _ComingBackState extends ConsumerState<ComingBack> {
  late final AppLifecycleListener _life;
  DateTime? _left;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: _onLeft, onShow: _onBack);
    // these work without anybody looking at them
    ref
      ..listenManual(waitingProvider, (_, _) {})
      ..listenManual(ringerProvider, (_, _) {})
      ..listenManual(timerRingerProvider, (_, _) {})
      ..listenManual(dailyRingerProvider, (_, _) {})
      // a dish that never reached the account is sent on the next start
      ..listenManual(dishesProvider, (_, _) {})
      ..listenManual(timersProvider, _onTimers)
      ..listenManual(watchmanProvider, (_, _) {});
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  /// A timer that ends while somebody looks is also felt.
  void _onTimers(List<CookTimer>? _, List<CookTimer> timers) {
    final now = DateTime.now();
    final justNow = now.subtract(const Duration(seconds: 1));
    if (timers.any((timer) => timer.isUpAt(now) && timer.until!.isAfter(justNow))) unawaited(HapticFeedback.heavyImpact());
  }

  void _onLeft() {
    _left = widget.now();
    ref.read(lockProvider.notifier).leave(widget.now());
    unawaited(ref.read(counterProvider).send());
    unawaited(ref.read(dishesProvider.notifier).send());
    ref.read(connectionProvider.notifier).rest();
    final phone = ref.read(phoneProvider);
    unawaited((phone.copies.sweep(), phone.pictures.sweep()).wait);
  }

  void _onBack() {
    final left = _left;
    _left = null;
    // first of all: nothing of the pages is drawn before it
    ref.read(lockProvider.notifier).comeBack(widget.now());
    ref.read(connectionProvider.notifier).wake();
    // a sleeping phone may have stopped the clock's own timer
    ref
      ..invalidate(minuteProvider)
      ..invalidate(mayRingProvider);
    unawaited(ref.read(waitingProvider.notifier).send());
    unawaited(ref.read(dishesProvider.notifier).send());
    final away = left == null ? Duration.zero : widget.now().difference(left);
    if (away >= ComingBack.aMoment) _askForOwn();
    if (away < ComingBack.aWhile) return;
    ref
      ..invalidate(configProvider)
      ..invalidate(startProvider)
      ..invalidate(seasonProvider)
      ..invalidate(recipesProvider)
      ..invalidate(postsProvider)
      ..invalidate(foodsProvider)
      // the reminders of the coming days are filled up from it
      ..invalidate(calendarProvider);
    if (ref.read(sessionProvider) != null) unawaited(ref.read(sessionProvider.notifier).refresh());
  }

  /// The copies stay on show meanwhile, and the server says "the same" when nothing changed.
  void _askForOwn() {
    if (ref.read(sessionProvider) == null) return;
    ref
      ..invalidate(peopleProvider)
      ..invalidate(planOfProvider)
      ..invalidate(myMedicinesProvider)
      ..invalidate(dayLogProvider)
      ..invalidate(myDishesProvider)
      ..invalidate(weeksProvider);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
