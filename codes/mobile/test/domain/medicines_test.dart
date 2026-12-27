import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';

import '../infra/phone.dart';

void main() {
  final mine = MyMedicinesDto.read(fixture('my_medicines'), 'mine');

  test('every hour belongs to one part of the day', () {
    expect(
      [
        for (final hour in [0, 3, 4, 10, 11, 15, 16, 19, 20, 23]) partAt(hour),
      ],
      const [
        DayPart.night,
        DayPart.night,
        DayPart.morning,
        DayPart.morning,
        DayPart.noon,
        DayPart.noon,
        DayPart.evening,
        DayPart.evening,
        DayPart.night,
        DayPart.night,
      ],
    );
  });

  test('a medicine that is taken twice a day is listed once', () {
    final taken = takenNow(mine);
    expect(taken.map((medicine) => medicine.id).toSet().length, taken.length);
    expect(taken.length, mine.taking);
    expect(genericsOf(mine), containsAll(['warfarin', 'metformin']));
  });

  test('what is important stands first, the rest as the server had it', () {
    final foods = heavyFirst(mine.checks.foods, (row) => row.severity);
    final firstMild = foods.indexWhere((row) => row.severity != Severity.serious);
    expect(foods.length, mine.checks.foods.length);
    expect(foods.skip(firstMild).every((row) => row.severity != Severity.serious), isTrue);
  });
}
