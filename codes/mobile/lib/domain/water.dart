import 'dart:math';

import 'package:pathya/domain/days.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

/// The glasses of water drunk, by the rules of the web (lib/glasses.ts). A count lasts until midnight, except while the plan follows a fast: there
/// midnight falls in the middle of the hours for drinking, so one count lasts the whole night, until the moment the server names for it.
class Water {
  const Water({this.until, this.glasses = 0, this.past = const {}});

  static Water read(Object? json, String at) {
    final map = readObject(json, at);
    return Water(
      until: readMaybe(map['until'], (json) => DateTime.fromMillisecondsSinceEpoch(readWhole(json, '$at.until'), isUtc: true)),
      glasses: readWhole(map['glasses'], '$at.glasses'),
      past: readMap(map['past'], '$at.past', readWhole),
    );
  }

  /// when this count ends; it keeps its own end, so it stays right without a connection
  final DateTime? until;
  final int glasses;

  /// the last days, by the day each count ended on
  final Map<String, int> past;

  Map<String, Object?> toJson() => {'until': until?.millisecondsSinceEpoch, 'glasses': glasses, 'past': past};

  int countAt(DateTime now) => (until?.isAfter(now) ?? false) ? glasses : 0;

  /// The count, and under its day for the week. While it runs, a count that moves to another day leaves the old one.
  Water counted(int glasses, {required DateTime until, required DateTime now}) {
    final running = (this.until?.isAfter(now) ?? false) ? waterDay(this.until!) : '';
    final day = waterDay(until);
    final count = glasses.clamp(0, waterGoal);
    final days = {...past, day: count}..removeWhere((name, _) => name == running && name != day);
    final kept = (days.keys.toList()..sort()).reversed.take(loggedDays).toSet();
    return Water(until: until, glasses: count, past: {...days}..removeWhere((name, _) => !kept.contains(name)));
  }
}

const waterGoal = 8;

/// The day a count belongs to: the one it ends on, at midnight or, before a fast, in the morning.
String waterDay(DateTime until) => dayOf(dhaka(until.subtract(const Duration(milliseconds: 1))));

typedef WaterEnd = ({DateTime at, bool isNight});

/// When the count that runs [now] ends, and whether it is one of a night between two fasts.
WaterEnd waterEnd(DateTime now, FastingDto? fasting) {
  final fast = fasting?.days.where((day) => _moment(day.waterEnds).isAfter(now)).firstOrNull;
  final midnight = instantOf(DateTime.parse('${shifted(dayOf(dhaka(now)), 1)}T00:00:00Z'));
  if (fast == null || fast.day.compareTo(shifted(dayOf(dhaka(now)), 1)) > 0) return (at: midnight, isNight: false);
  // the evening before the first fast is still an ordinary day
  return (at: _moment(fast.waterEnds), isNight: fast.number > 1);
}

/// A moment without an offset is by the clock of Bangladesh, as the whole app is.
DateTime _moment(String written) => RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(written) ? DateTime.parse(written) : DateTime.parse('$written+06:00');

/// The counts of the last [days] days, oldest first; null for a day nobody counted.
List<(String, int?)> waterWeek(Water water, String today, {int days = 7}) => [
  for (var back = max(1, days) - 1; back >= 0; back -= 1)
    if (shifted(today, -back) case final String day) (day, water.past[day]),
];
