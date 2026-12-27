import 'package:pathya/domain/days.dart';
import 'package:pathya/generated/dtos.dart';

/// What the graphs of Today are drawn from: the same choices as on the web (components/dash).

/// The item of a list for a day: another one tomorrow, the same for everybody today.
Item? pickFor<Item>(List<Item> items, int day, [int salt = 0]) => items.isEmpty ? null : items[(day + salt) % items.length];

/// Up to [count] items of the day, never one twice.
List<Item> someFor<Item>(List<Item> items, int day, int count, int salt) {
  final left = [...items];
  final picked = <Item>[];
  for (var turn = 0; turn < count && left.isNotEmpty; turn += 1) {
    picked.add(left.removeAt((day + salt + turn * 5) % left.length));
  }
  return picked;
}

const lowGi = 55;
const highGi = 70;

/// Foods of the plan side by side, slowest first: three of the good ones that are slow, two of the careful ones that are fast.
List<FoodSearchDto> ladderOf(List<FoodSearchDto> foods, PlanFoodsDto plan, int day) {
  final good = {for (final food in plan.recommended) food.slug};
  final careful = {for (final food in plan.limit) food.slug, for (final food in plan.avoid) food.slug};
  bool isSlow(FoodSearchDto food) => food.gi != null && food.gi! <= lowGi;
  bool isFast(FoodSearchDto food) => food.gi != null && food.gi! > lowGi;
  return [
    ...someFor(
      [
        for (final food in foods)
          if (good.contains(food.slug) && isSlow(food)) food,
      ],
      day,
      3,
      3,
    ),
    ...someFor(
      [
        for (final food in foods)
          if (careful.contains(food.slug) && isFast(food)) food,
      ],
      day,
      2,
      11,
    ),
  ]..sort((one, other) => one.gi!.compareTo(other.gi!));
}

GlycemicBand bandOf(num gi) => gi <= lowGi
    ? GlycemicBand.low
    : gi < highGi
    ? GlycemicBand.medium
    : GlycemicBand.high;

/// How many foods are in season in each month, January first.
List<int> seasonCounts(List<FoodSearchDto> foods) => [for (var month = 1; month <= 12; month += 1) foods.where((food) => food.season.contains(month)).length];

typedef GroupCount = ({String group, int recommended, int limit, int avoid});

/// The plan's foods by group, the fullest group first.
List<GroupCount> groupCounts(PlanFoodsDto foods, Iterable<String> groups) {
  int of(List<PlanFoodDto> list, String group) => list.where((food) => food.category == group).length;
  return [for (final group in groups) (group: group, recommended: of(foods.recommended, group), limit: of(foods.limit, group), avoid: of(foods.avoid, group))]
    ..removeWhere((row) => sumOf(row) == 0)
    ..sort((one, other) => sumOf(other) - sumOf(one));
}

int sumOf(GroupCount row) => row.recommended + row.limit + row.avoid;

num amountOf(NutrientsDto eaten, MeterKey key) =>
    switch (key) {
      MeterKey.kcal => eaten.kcal,
      MeterKey.sugar => eaten.sugarG,
      MeterKey.satFat => eaten.satFatG,
      MeterKey.sodium => eaten.sodiumMg,
      MeterKey.protein => eaten.proteinG,
      MeterKey.fibre => eaten.fibreG,
      MeterKey.iron => eaten.ironMg,
      MeterKey.calcium => eaten.calciumMg,
      MeterKey.potassium => eaten.potassiumMg,
      MeterKey.unknown => null,
    } ??
    0;

/// Every day of the last two weeks with what was written on it; null where nothing was: that is not a zero.
List<(String, DaySummaryDto?)> columnsOf(MealRangeDto range) {
  final written = {for (final day in range.days) day.date: day};
  return [
    for (var back = loggedDays - 1; back >= 0; back -= 1)
      if (shifted(range.to, -back) case final String date) (date, written[date]),
  ];
}

/// One reading over time, or the two numbers of blood pressure together.
typedef Measure = ({List<LabKind> kinds, List<String> days, List<List<LabDto>> rows});

const _together = [
  [LabKind.bpSystolic, LabKind.bpDiastolic],
  [LabKind.weightKg],
  [LabKind.fastingGlucose],
  [LabKind.hba1c],
  [LabKind.hemoglobin],
  [LabKind.tsh],
  [LabKind.alt],
];

/// The three measures taken last, the newest first.
List<Measure> measuresOf(List<LabDto> labs) {
  final found = <Measure>[];
  for (final kinds in _together) {
    final rows = [for (final kind in kinds) labs.where((lab) => lab.kind == kind).toList()..sort((one, other) => one.takenOn.compareTo(other.takenOn))];
    if (rows.any((row) => row.isEmpty)) continue;
    final days = {
      for (final row in rows)
        for (final lab in row) lab.takenOn,
    }.toList()..sort();
    found.add((kinds: kinds, days: days, rows: rows));
  }
  found.sort((one, other) => other.days.last.compareTo(one.days.last));
  return found.take(3).toList();
}

/// What a line shows on each of [days]: the last value of the day.
List<double?> valuesOn(List<String> days, List<LabDto> row) => [for (final day in days) row.where((lab) => lab.takenOn == day).lastOrNull?.value.toDouble()];
