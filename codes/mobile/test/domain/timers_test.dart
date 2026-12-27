import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/timers.dart';

final _now = DateTime(2026, 12, 27, 18);

CookTimer _timer({int place = 0, int seconds = 900}) => CookTimer(
  place: place,
  recipe: (slug: 'dal', title: 'Dal'),
  step: 1,
  total: Duration(seconds: seconds),
  until: _now.add(Duration(seconds: seconds)),
  left: Duration(seconds: seconds),
  more: const Duration(minutes: 5),
);

void main() {
  test('a timer counts by the moment it ends, however long nobody looked', () {
    final timer = _timer();
    expect(timer.leftAt(_now.add(const Duration(minutes: 10))), const Duration(minutes: 5));
    expect(timer.isUpAt(_now.add(const Duration(minutes: 14))), isFalse);
    expect(timer.isUpAt(_now.add(const Duration(minutes: 15))), isTrue);
    expect(timer.leftAt(_now.add(const Duration(hours: 1))), Duration.zero);
  });

  test('a paused timer loses no time, and goes on with what was left', () {
    final paused = _timer().pausedAt(_now.add(const Duration(minutes: 5)));
    expect(paused.isPaused, isTrue);
    expect(paused.isUpAt(_now.add(const Duration(days: 1))), isFalse);
    final later = _now.add(const Duration(hours: 3));
    expect(paused.resumedAt(later).until, later.add(const Duration(minutes: 10)));
  });

  test('a minute more counts from now once it rang, and never makes the ring overfull', () {
    final rang = _timer(seconds: 30);
    final later = _now.add(const Duration(minutes: 2));
    final longer = rang.longerAt(later, const Duration(minutes: 1));
    expect(longer.until, later.add(const Duration(minutes: 1)));
    expect(longer.total, const Duration(minutes: 1));
    expect(rang.pausedAt(_now).longerAt(_now, const Duration(minutes: 1)).isPaused, isTrue);
  });

  test('a timer comes back from the phone as it was written', () {
    final timer = _timer();
    final back = CookTimer.read(jsonDecode(jsonEncode(timer)), 'timer');
    expect(back.toJson(), timer.toJson());
    const own = CookTimer(place: 2, total: Duration(minutes: 3), left: Duration(minutes: 2));
    expect(CookTimer.read(jsonDecode(jsonEncode(own)), 'timer').toJson(), own.toJson());
  });

  test('a free place is the lowest, and there are only so many', () {
    expect(freePlaceOf([_timer(), _timer(place: 2)]), 1);
    expect(freePlaceOf([for (var place = 0; place < mostTimers; place += 1) _timer(place: place)]), isNull);
  });

  test('the first to look at ends first; paused ones come last', () {
    final soon = _timer(place: 1, seconds: 60);
    expect(firstOf([_timer(), soon, _timer(place: 2, seconds: 5).pausedAt(_now)]), soon);
    expect(firstOf(const []), isNull);
  });

  test('times read as people say them', () {
    expect(clockText(247), '4:07');
    expect(clockText(3729), '1:02:09');
    expect(spelled(90), (word: 'cook.seconds', count: 90));
    expect(spelled(1200), (word: 'cook.minutes', count: 20));
    expect(spelled(7200), (word: 'cook.hours', count: 2));
  });
}
