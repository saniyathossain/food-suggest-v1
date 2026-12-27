import 'package:pathya/generated/dtos.dart';

/// Medicines as the pages show them: when in the day, what weighs most, and which to look at together. Nothing here speaks of a dose.

/// so many can be looked at together; the server takes no more
const mostTogether = 10;

/// Which part of the day it is at an [hour] of the clock.
DayPart partAt(int hour) => switch (hour) {
  >= 4 && < 11 => DayPart.morning,
  >= 11 && < 16 => DayPart.noon,
  >= 16 && < 20 => DayPart.evening,
  _ => DayPart.night,
};

/// What is important first; the order among equals stays the server's.
List<Row> heavyFirst<Row>(List<Row> rows, Severity Function(Row row) weightOf) => [
  ...rows.where((row) => weightOf(row) == Severity.serious),
  ...rows.where((row) => weightOf(row) != Severity.serious),
];

/// Each medicine that is taken now, once, however many times a day it stands in.
List<ProfileMedicineDto> takenNow(MyMedicinesDto mine) => {
  for (final part in mine.day)
    for (final medicine in part.medicines) medicine.id: medicine,
  for (final medicine in mine.noTime) medicine.id: medicine,
}.values.toList();

/// The library's names of what somebody takes: only those can be checked.
List<String> genericsOf(MyMedicinesDto mine) => {for (final medicine in takenNow(mine)) ?medicine.generic?.slug}.toList();

/// The brand's own name first, then the medicine in it, its group and who makes it.
String aboutMedicine(ProfileMedicineDto medicine) => [
  if (medicine.generic case final generic?) ...[if (generic.name != medicine.name) generic.name, generic.group],
  ?medicine.company,
].where((words) => words.isNotEmpty).join(' · ');

enum MedicineSort {
  az('az', 'list.sorts.az'),
  za('za', 'list.sorts.za'),
  conflicts('conflicts', 'library.mostNotes'),
  foodNotes('food_notes', 'list.sorts.foodNotes'),
  drugConflicts('drug_conflicts', 'list.sorts.drugConflicts'),
  group('group', 'list.sorts.group'),
  timing('timing', 'list.sorts.timing');

  const MedicineSort(this.wire, this.word);

  final String wire;

  /// what the page calls it, by its name in the language files
  final String word;
}

/// What the list of medicines is narrowed to, and its order.
typedef MedicineFilter = ({String words, String group, FoodTiming? timing, MedicineSort sort});

const everyMedicine = (words: '', group: '', timing: null, sort: MedicineSort.az);
