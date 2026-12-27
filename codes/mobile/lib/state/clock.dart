import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/days.dart';

/// The time in Bangladesh, told again at every full minute. Tests put their own hour here.
class MinuteClock extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = _now();
    final timer = Timer(Duration(seconds: 60 - now.second), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
    return now;
  }

  static DateTime _now() => dhaka(DateTime.now());
}

final minuteProvider = NotifierProvider.autoDispose<MinuteClock, DateTime>(MinuteClock.new);

/// "2026-12-26", changed only when the day does
final todayProvider = Provider.autoDispose<String>((ref) => ref.watch(minuteProvider.select(dayOf)));
