import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/water.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The glasses this person counted, on this phone only.
class WaterKeeper extends AsyncNotifier<Water> {
  static const _name = 'water';

  @override
  Future<Water> build() async {
    if (ref.watch(sessionProvider.select((session) => session?.token)) == null) return const Water();
    final kept = await ref.watch(phoneProvider).vault.read(_name);
    if (kept == null) return const Water();
    try {
      return Water.read(jsonDecode(kept), _name);
    } on ShapeError {
      return const Water();
    }
  }

  void keep(Water water) {
    final token = ref.read(sessionProvider)?.token;
    if (token == null) return;
    state = AsyncData(water);
    unawaited(ref.read(phoneProvider).vault.write(_name, jsonEncode(water.toJson()), isWanted: () => ref.read(sessionProvider)?.token == token));
  }
}

final waterProvider = AsyncNotifierProvider<WaterKeeper, Water>(WaterKeeper.new);

/// The count that runs now.
class Glasses {
  const Glasses({required this.count, required this.isNight, required this.day, required this.water, required this._now, required this._ends});

  final int count;

  /// one of a night between two fasts
  final bool isNight;
  final String day;
  final Water water;
  final DateTime _now;
  final DateTime _ends;

  /// a glass poured before the times had arrived was counted up to midnight
  bool get isElsewhere => count > 0 && water.until != _ends;

  Water counted(int glasses) => water.counted(glasses, until: _ends, now: _now);
}

/// null until the phone has read it
final glassesProvider = Provider.autoDispose<Glasses?>((ref) {
  final water = ref.watch(waterProvider).value;
  final now = instantOf(ref.watch(minuteProvider));
  final fasting = ref.watch(planFastingProvider);
  if (water == null) return null;
  final count = water.countAt(now);
  final ends = waterEnd(now, fasting.shown);
  // while the times are not known, a count that runs keeps the end it has
  final isKnown = fasting.hasValue || count == 0;
  return Glasses(count: count, isNight: ends.isNight, day: waterDay(ends.at), water: water, now: now, ends: isKnown ? ends.at : water.until!);
});
