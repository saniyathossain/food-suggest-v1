import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/domain/search.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/domain/water.dart';
import 'package:pathya/generated/dtos.dart';

import '../infra/phone.dart';

WaitingMeal _meal(String key, {int? entry}) =>
    WaitingMeal(key: key, person: 1, day: '2026-12-27', name: 'Rice', food: 'rice', meal: MealTime.lunch, grams: 100, kcal: 130, entry: entry);

WaitingDish _dish(String key, {int? entry}) => WaitingDish(
  key: key,
  person: 1,
  day: '2026-12-27',
  meal: MealTime.dinner,
  what: const Eaten(title: 'Dal', recipe: 'masoor-dal-low-oil', kcal: 200),
  share: 1.5,
  entry: entry,
);

CalendarDayDto _day(String day, {String offset = '+06:00', List<String> fasts = const []}) => CalendarDayDto(
  day: day,
  fasts: fasts,
  times: DayTimesDto(sehriEnds: '05:00', fajr: '05:06', iftar: '17:30', sehriAt: '${day}T05:00:00$offset', iftarAt: '${day}T17:30:00$offset', official: false),
);

FastingDto _fast(List<(String, int)> days) => FastingDto.read({
  ...fixture('fasting')! as Map<String, Object?>,
  'days': [
    for (final (day, number) in days)
      {
        ...((fixture('fasting')! as Map<String, Object?>)['days']! as List<Object?>).first! as Map<String, Object?>,
        'day': day,
        'number': number,
        'water_ends': '${day}T05:00:00',
      },
  ],
}, 'fasting');

/// by the clock of Dhaka
DateTime _at(String written) => DateTime.parse('$written+06:00').toUtc();

void main() {
  group('the meal log', () {
    final log = DayLogDto.read(fixture('day_log'), 'day_log');
    final entry = log.entries.first.id.toInt();

    test('a dish stands beside the foods, and one with the number of a food is not mistaken for it', () {
      final dish = log.dishes.first.id.toInt();
      final foods = foodsOf(log, [_dish('d'), WaitingRemoval(key: 'r', person: 1, day: '2026-12-27', name: 'x', entry: dish)]);
      expect(foods.where((food) => food.isDish).length, 2);
      expect(foods.last.kcal, 300);
      final gone = foodsOf(log, [WaitingRemoval(key: 'r', person: 1, day: '2026-12-27', name: 'x', entry: dish, isDish: true)]);
      expect(gone.any((food) => food.isDish), isFalse);
      expect(gone.length, log.entries.length);
    });

    test('shows what waits beside what the server told, and hides what was removed', () {
      final removal = WaitingRemoval(key: 'r', person: 1, day: '2026-12-27', name: 'Rice', entry: entry);
      final foods = foodsOf(log, [_meal('a'), removal]);
      expect(foods.length, log.entries.length + log.dishes.length);
      expect(foods.where((food) => food.isWaiting).map((food) => food.key), ['a']);
      expect(foods.any((food) => food.entry == entry), isFalse);
    });

    test('a sent meal is not shown twice once the day was read again, nor after it was removed', () {
      expect(foodsOf(log, [_meal('a', entry: entry)]).length, log.entries.length + log.dishes.length);
      final gone = WaitingRemoval(key: 'r', person: 1, day: '2026-12-27', name: 'Rice', entry: 999999);
      expect(foodsOf(null, [_meal('a', entry: 999999), gone]), isEmpty);
    });

    test('a change comes back from the phone as it was written', () {
      for (final change in [
        _meal('a'),
        _dish('d'),
        _dish('e', entry: 4),
        _meal('b', entry: 4),
        const WaitingRemoval(key: 'c', person: 1, day: '2026-12-27', name: 'x', entry: 3),
      ]) {
        final back = Waiting.read(change.toJson(), 'change');
        expect(back.toJson(), change.toJson());
        expect(back.isSent, change.isSent);
      }
    });

    test('takes Bangla digits, and no portion the server would refuse', () {
      expect(
        [
          for (final written in ['১৫০', ' 80 ', '0', '3001', '-5', '1.5', '']) gramsIn(written),
        ],
        [150, 80, null, null, null, null, null],
      );
    });

    test('shows the meals of the day, and any other that was eaten', () {
      expect(mealsShown(const [], isFast: true, wantsAll: false), [MealTime.sehri, MealTime.iftar, MealTime.dinner]);
      expect(mealsShown(foodsOf(null, [_meal('a')]), isFast: true, wantsAll: false), contains(MealTime.lunch));
      expect(mealsShown(const [], isFast: false, wantsAll: true), hasLength(6));
    });

    test('guesses the meal by the hour', () {
      expect(
        [
          for (final hour in [8, 13, 17, 21]) mealAt(hour, isFast: false),
        ],
        [MealTime.breakfast, MealTime.lunch, MealTime.snack, MealTime.dinner],
      );
      expect(
        [
          for (final hour in [4, 18, 21]) mealAt(hour, isFast: true),
        ],
        [MealTime.sehri, MealTime.iftar, MealTime.dinner],
      );
    });
  });

  group('water', () {
    test('a count ends at midnight in Bangladesh', () {
      final now = _at('2026-12-27T22:00:00');
      final water = const Water().counted(3, until: waterEnd(now, null).at, now: now);
      expect((water.countAt(_at('2026-12-27T23:59:00')), water.countAt(_at('2026-12-28T00:01:00'))), (3, 0));
      expect(water.past, {'2026-12-27': 3});
    });

    test('between two fasts one count lasts the whole night', () {
      final fast = _fast([('2027-02-08', 1), ('2027-02-09', 2), ('2027-02-10', 3)]);
      final evening = _at('2027-02-08T19:00:00');
      final ends = waterEnd(evening, fast);
      expect((ends.at, ends.isNight), (_at('2027-02-09T05:00:00'), true));
      final water = const Water().counted(4, until: ends.at, now: evening);
      expect((water.countAt(_at('2027-02-09T04:00:00')), water.countAt(_at('2027-02-09T05:01:00'))), (4, 0));
      expect(water.past.keys, ['2027-02-09']);
      // far before the first fast, days are days
      expect(waterEnd(_at('2027-01-20T19:00:00'), fast).isNight, isFalse);
    });

    test('never more than the goal nor less than nothing, and a week knows which days nobody counted', () {
      final now = _at('2026-12-27T10:00:00');
      final until = waterEnd(now, null).at;
      expect(const Water().counted(99, until: until, now: now).glasses, waterGoal);
      expect(const Water().counted(-1, until: until, now: now).glasses, 0);
      final week = waterWeek(const Water(past: {'2026-12-25': 6}), '2026-12-27');
      expect((week.length, week.first.$1, week[4], week.last), (7, '2026-12-21', ('2026-12-25', 6), ('2026-12-27', null)));
    });
  });

  group('suhoor and iftar', () {
    final days = [
      _day('2026-12-27', fasts: ['monday']),
      _day('2026-12-28'),
      _day('2026-12-29', fasts: ['monday']),
    ];

    test('the next moment is right wherever the place is', () {
      expect(nextTime(days, _at('2026-12-27T04:00:00'))?.isSuhoor, isTrue);
      expect(nextTime(days, _at('2026-12-27T12:00:00'))?.isSuhoor, isFalse);
      expect(nextTime(days, _at('2026-12-27T18:00:00'))?.at, _at('2026-12-28T05:00:00'));
      expect(nextTime([_day('2026-12-27', offset: '-05:00')], _at('2026-12-27T12:00:00'))?.isSuhoor, isTrue);
      expect(nextTime(days, _at('2027-01-01T00:00:00')), isNull);
    });

    test('a day over is left out of an older answer', () {
      expect(daysAhead(days, _at('2026-12-27T18:00:00'), '2026-12-27').first.day, '2026-12-28');
    });

    test('only days of a kept fast ring, only what was chosen, and only what is still to come', () {
      final both = remindersOf(days, {'monday'}, const ReminderChoice(suhoorLead: 45, iftar: true), _at('2026-12-27T12:00:00'));
      expect(
        [for (final one in both) (one.at, one.isSuhoor)],
        [(_at('2026-12-27T17:30:00'), false), (_at('2026-12-29T04:15:00'), true), (_at('2026-12-29T17:30:00'), false)],
      );
      expect(remindersOf(days, {}, const ReminderChoice(suhoorLead: 45, iftar: true), _at('2026-12-27T00:00:00')), isEmpty);
      expect(remindersOf(days, {'monday'}, const ReminderChoice(iftar: true), _at('2026-12-27T00:00:00')).any((one) => one.isSuhoor), isFalse);
    });

    test('never more reminders than an iPhone keeps', () {
      final many = [
        for (var at = 1; at <= 31; at += 1)
          for (final month in ['01', '03']) _day('2027-$month-${'$at'.padLeft(2, '0')}', fasts: ['x']),
      ];
      expect(remindersOf(many, {'x'}, const ReminderChoice(suhoorLead: 15, iftar: true), _at('2026-12-31T00:00:00')), hasLength(mostReminders));
    });

    test('a lead nobody can choose turns the reminder off', () {
      expect(ReminderChoice.read({'suhoor': 7, 'iftar': false}, 'x').isOn, isFalse);
    });
  });

  test('typed words are found in any order and any case', () {
    expect(isAbout('Type-2 Diabetes', 'diabetes type'), isTrue);
    expect(isAbout('লাল চালের ভাত', 'ভাত লাল'), isTrue);
    expect(isAbout('Rice', 'rice fish'), isFalse);
  });
}
