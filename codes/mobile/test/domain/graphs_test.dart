import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/curve.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/charts/scale.dart';

import '../infra/phone.dart';

LabDto _lab(LabKind kind, num value, String day) => LabDto.read({'id': 1, 'kind': kind.wire, 'value': value, 'unit': 'u', 'taken_on': day, 'note': ''}, 'lab');

void main() {
  test('a soft line never leaves the room between two points, however steep its neighbours are', () {
    const spots = [Offset(0, 100), Offset(10, 99), Offset(20, 0), Offset(30, 0), Offset(40, 80), Offset(50, 79)];
    for (final (at, bend) in bendsOf(spots).indexed) {
      final (from, to) = (spots[at], spots[at + 1]);
      final (least, most) = from.dy < to.dy ? (from.dy, to.dy) : (to.dy, from.dy);
      final line = bend.computeMetrics().single;
      for (var part = 0.0; part <= 1; part += 0.05) {
        final y = line.getTangentForOffset(line.length * part)!.position.dy;
        expect(y, inInclusiveRange(least - 0.1, most + 0.1), reason: 'piece $at');
      }
    }
    expect(bendsOf(const [Offset.zero]), isEmpty);
  });

  test('the steps of a graph are round and stand under its top', () {
    expect(
      [
        for (final most in [2200.0, 11.0, 0.9, 66.0]) stepFor(most),
      ],
      [1000, 5, 0.5, 25],
    );
    final scale = Scale.fromZero(const [1980, 2400]);
    expect(scale.marks, [1000, 2000]);
    expect((scale.partOf(0), scale.partOf(scale.top)), (0, 1));
    final flat = Scale.around(const [5, 5]);
    expect(flat.partOf(5), closeTo(0.5, 0.001));
  });

  test('figures are written as short as they can be', () {
    expect([brief(7), brief(7.5), brief(7.04), amount(130.4), amount(3.26)], ['7', '7.5', '7', '130', '3.3']);
  });

  test('two weeks have fourteen columns, and a day without a meal is no zero', () {
    final range = MealRangeDto.read(fixture('weeks'), 'weeks');
    final columns = columnsOf(range);
    expect((columns.length, columns.last.$1), (loggedDays, range.to));
    expect(columns.where((column) => column.$2 == null), hasLength(loggedDays - range.days.length));
  });

  test('blood pressure needs both numbers, and three measures are shown, the newest first', () {
    final labs = [
      _lab(LabKind.bpSystolic, 130, '2026-12-01'),
      _lab(LabKind.weightKg, 70, '2026-12-02'),
      _lab(LabKind.weightKg, 72, '2026-11-02'),
      _lab(LabKind.hba1c, 7, '2026-10-01'),
      _lab(LabKind.tsh, 2, '2026-12-05'),
      _lab(LabKind.alt, 30, '2026-01-05'),
    ];
    expect(measuresOf(labs).map((measure) => measure.kinds.first), [LabKind.tsh, LabKind.weightKg, LabKind.hba1c]);
    final both = measuresOf([...labs, _lab(LabKind.bpDiastolic, 85, '2026-12-06')]).first;
    expect(both.kinds, [LabKind.bpSystolic, LabKind.bpDiastolic]);
    expect(valuesOn(both.days, both.rows.first), [130, null]);
  });

  test('the ladder has slow foods of the plan and fast ones to be careful with, slowest first', () {
    final plan = PersonalPlanDto.read(fixture('plan'), 'plan').plan.foods;
    final foods = [for (final food in fixture('foods')! as List<Object?>) FoodSearchDto.read(food, 'food')];
    final good = plan.recommended.map((food) => food.slug);
    for (var day = 0; day < 20; day += 1) {
      final ladder = ladderOf(foods, plan, day);
      expect(ladder.map((food) => food.slug).toSet(), hasLength(ladder.length));
      expect([for (final food in ladder) food.gi!], orderedEquals([for (final food in ladder) food.gi!]..sort()));
      for (final food in ladder) {
        expect(food.gi! <= lowGi, good.contains(food.slug));
      }
    }
    expect([bandOf(55), bandOf(56), bandOf(70)], [GlycemicBand.low, GlycemicBand.medium, GlycemicBand.high]);
  });

  test('the groups of a plan stand fullest first, and an empty one not at all', () {
    final plan = PersonalPlanDto.read(fixture('plan'), 'plan').plan.foods;
    final rows = groupCounts(plan, {
      for (final food in [...plan.recommended, ...plan.limit, ...plan.avoid]) food.category,
      'nothing',
    });
    expect(rows.map(sumOf).reduce((one, other) => one + other), plan.recommended.length + plan.limit.length + plan.avoid.length);
    expect(rows.any((row) => row.group == 'nothing'), isFalse);
    expect([for (final row in rows) sumOf(row)], orderedEquals(<int>[for (final row in rows) sumOf(row)]..sort((one, other) => other - one)));
  });
}
