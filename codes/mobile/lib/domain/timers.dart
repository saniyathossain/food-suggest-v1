import 'package:pathya/shared/reading.dart';

/// No more than these at once: there are only so many pots on a stove.
const mostTimers = 6;

/// One that rang and that nobody put away leaves on its own.
const forgotten = Duration(hours: 2);

typedef TimedRecipe = ({String slug, String title});

/// A cooking timer. It is known by the moment it ends, so it counts the same time whether the app is open, closed or was away.
class CookTimer {
  const CookTimer({required this.place, required this.total, this.recipe, this.step, this.until, this.left = Duration.zero, this.more = Duration.zero});

  static CookTimer read(Object? json, String at) {
    final map = readObject(json, at);
    Duration span(String name) => Duration(milliseconds: readWhole(map[name], '$at.$name'));
    return CookTimer(
      place: readWhole(map['place'], '$at.place'),
      recipe: readMaybe(map['slug'], (slug) => (slug: readText(slug, '$at.slug'), title: readText(map['title'], '$at.title'))),
      step: readMaybe(map['step'], (step) => readWhole(step, '$at.step')),
      total: span('total'),
      until: readMaybe(map['until'], (until) => DateTime.fromMillisecondsSinceEpoch(readWhole(until, '$at.until'))),
      left: span('left'),
      more: span('more'),
    );
  }

  /// which of the [mostTimers] it is
  final int place;

  /// null for one the cook set for themself
  final TimedRecipe? recipe;

  /// which step, from 0
  final int? step;
  final Duration total;

  /// when it ends; null while it is paused
  final DateTime? until;

  /// what was left when it was paused
  final Duration left;

  /// "30 to 40 minutes": how much longer it may take after the ring
  final Duration more;

  bool get isPaused => until == null;

  bool isUpAt(DateTime now) => until != null && !until!.isAfter(now);

  /// never below nothing
  Duration leftAt(DateTime now) {
    final left = until?.difference(now) ?? this.left;
    return left.isNegative ? Duration.zero : left;
  }

  CookTimer _with({required DateTime? until, required Duration left, Duration? total}) =>
      CookTimer(place: place, recipe: recipe, step: step, total: total ?? this.total, until: until, left: left, more: more);

  CookTimer pausedAt(DateTime now) => _with(until: null, left: leftAt(now));

  CookTimer resumedAt(DateTime now) => _with(until: now.add(left), left: left);

  /// Also after it rang.
  CookTimer longerAt(DateTime now, Duration by) {
    final left = leftAt(now) + by;
    return _with(until: isPaused ? null : now.add(left), left: left, total: left > total ? left : total);
  }

  Map<String, Object?> toJson() => {
    'place': place,
    'slug': recipe?.slug,
    'title': recipe?.title,
    'step': step,
    'total': total.inMilliseconds,
    'until': until?.millisecondsSinceEpoch,
    'left': left.inMilliseconds,
    'more': more.inMilliseconds,
  };
}

/// The lowest place that is free; null when every one is taken.
int? freePlaceOf(List<CookTimer> timers) {
  final taken = {for (final timer in timers) timer.place};
  for (var place = 0; place < mostTimers; place += 1) {
    if (!taken.contains(place)) return place;
  }
  return null;
}

/// The one to look at first: one that rang, then the one that ends next, then those that are paused.
CookTimer? firstOf(List<CookTimer> timers) {
  if (timers.isEmpty) return null;
  final never = DateTime(9999);
  return timers.reduce((one, other) => (other.until ?? never).isBefore(one.until ?? never) ? other : one);
}

/// "4:07", from an hour on "1:02:09".
String clockText(int seconds) {
  String two(int value) => '$value'.padLeft(2, '0');
  final minutes = seconds ~/ 60 % 60;
  final hours = seconds ~/ 3600;
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds % 60)}' : '$minutes:${two(seconds % 60)}';
}

/// How a time is said: 90 seconds stay seconds, 20 minutes are minutes, 2 hours are hours.
({String word, int count}) spelled(int seconds) => switch (seconds) {
  _ when seconds % 60 != 0 => (word: 'cook.seconds', count: seconds),
  _ when seconds % 3600 == 0 => (word: 'cook.hours', count: seconds ~/ 3600),
  _ => (word: 'cook.minutes', count: seconds ~/ 60),
};
