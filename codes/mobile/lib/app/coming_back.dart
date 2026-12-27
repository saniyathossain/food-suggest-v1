import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/lock.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/waiting.dart';

/// Lets the app rest while nobody looks at it, and asks again for what may have changed when somebody comes back after a while.
class ComingBack extends ConsumerStatefulWidget {
  const ComingBack({required this.child, this.now = DateTime.now, super.key});

  final Widget child;
  final DateTime Function() now;

  static const aWhile = Duration(minutes: 10);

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
      ..listenManual(watchmanProvider, (_, _) {});
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _onLeft() {
    _left = widget.now();
    ref.read(lockProvider.notifier).leave(widget.now());
    unawaited(ref.read(counterProvider).send());
    ref.read(connectionProvider.notifier).rest();
    unawaited(ref.read(phoneProvider).copies.sweep());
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
    if (left == null || widget.now().difference(left) < ComingBack.aWhile) return;
    ref
      ..invalidate(configProvider)
      ..invalidate(startProvider)
      ..invalidate(seasonProvider)
      ..invalidate(recipesProvider)
      ..invalidate(postsProvider)
      ..invalidate(foodsProvider)
      // the reminders of the coming days are filled up from it
      ..invalidate(calendarProvider);
    if (ref.read(sessionProvider) == null) return;
    ref
      ..invalidate(peopleProvider)
      ..invalidate(planOfProvider)
      ..invalidate(dayLogProvider)
      ..invalidate(weeksProvider);
    unawaited(ref.read(sessionProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
