import 'dart:convert';

import 'package:pathya/domain/forms.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/digits.dart';

/// A person while their form is being filled in: every number as it is typed, everything else as it is chosen. It holds all the server knows of
/// a person's form, also what no field shows, for a saved form takes the place of the whole person.
class PersonDraft {
  PersonDraft.of(PersonDto? person, {required bool isBangla})
    : name = person?.name ?? '',
      relation = person?.relation ?? Kinship.spouse,
      gender = person?.gender ?? Gender.female,
      pregnancy = person?.pregnancy ?? Pregnancy.none,
      mode = person?.mode ?? 'everyday',
      activity = person?.activity,
      budget = person?.budget,
      place = person?.place,
      _country = person?.country,
      birthYear = _typed(person?.birthYear, isBangla: isBangla),
      height = _typed(person?.heightCm, isBangla: isBangla),
      waist = _typed(person?.waistCm, isBangla: isBangla),
      sleep = _typed(person?.sleepHours, isBangla: isBangla),
      allergies = person?.allergies.join('\n') ?? '',
      surgeries = person?.surgeries.join('\n') ?? '',
      allergens = {...?person?.allergens},
      conditions = {for (final row in person?.conditions ?? const <ProfileConditionDto>[]) row.condition.slug: _typed(row.diagnosedYear, isBangla: isBangla)};

  String name;
  Kinship relation;
  Gender gender;
  Pregnancy pregnancy;

  /// the slug of the way of eating
  String mode;
  Activity? activity;
  Budget? budget;
  String? place;
  final String? _country;
  String birthYear;
  String height;
  String waist;
  String sleep;

  /// one to a line
  String allergies;
  String surgeries;
  final Set<Allergen> allergens;

  /// slug to the year it was found, or ''
  final Map<String, String> conditions;

  static String _typed(num? value, {required bool isBangla}) {
    if (value == null) return '';
    return digits(value == value.roundToDouble() ? '${value.round()}' : '$value', isBangla: isBangla);
  }

  static num? _number(String typed) => num.tryParse(latinDigits(typed.trim()).replaceAll(',', '.'));

  /// the server counts these in whole numbers
  static int? _whole(String typed) => _number(typed)?.round();

  static List<String> _lines(String text) => [
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  /// The server knows a choice this version of the app does not: writing the form back would lose it.
  bool get isBeyondUs =>
      relation == Kinship.unknown ||
      gender == Gender.unknown ||
      pregnancy == Pregnancy.unknown ||
      activity == Activity.unknown ||
      budget == Budget.unknown ||
      allergens.contains(Allergen.unknown);

  /// What is wrong, by the server's names of the fields: each the name of the word that says it.
  Map<String, String> faults({required int thisYear}) {
    bool isOutside(String typed, num least, num most) {
      if (typed.trim().isEmpty) return false;
      final value = _number(typed);
      return value == null || value < least || value > most;
    }

    return {
      if (name.trim().isEmpty) 'name': 'account.wrong.name',
      'birth_year': ?birthYearFault(birthYear, thisYear: thisYear),
      if (conditions.values.any((year) => birthYearFault(year, thisYear: thisYear) != null)) 'conditions': 'account.wrong.conditions',
      if (isOutside(height, 50, 250)) 'height_cm': 'account.wrong.height_cm',
      if (isOutside(waist, 30, 250)) 'waist_cm': 'account.wrong.waist_cm',
      if (isOutside(sleep, 0, 24)) 'sleep_hours': 'account.wrong.sleep_hours',
    };
  }

  ProfileInputDto get body => ProfileInputDto(
    name: name.trim(),
    relation: relation,
    birthYear: _whole(birthYear),
    gender: gender,
    country: _country,
    pregnancy: gender == Gender.female ? pregnancy : Pregnancy.none,
    mode: mode,
    allergies: _lines(allergies),
    surgeries: _lines(surgeries),
    conditions: [for (final MapEntry(key: slug, value: year) in conditions.entries) ConditionInputDto(slug: slug, diagnosedYear: _whole(year))],
    heightCm: _whole(height),
    waistCm: _whole(waist),
    activity: activity,
    sleepHours: _number(sleep),
    budget: budget,
    allergens: [...allergens],
    place: place,
  );

  /// The same for two forms that say the same: the order things were pressed in is no change, and neither is a number that cannot be read yet.
  String get mark => jsonEncode({
    ...body.toJson(),
    'typed': [birthYear, height, waist, sleep],
    'years': [for (final slug in conditions.keys.toList()..sort()) '$slug ${conditions[slug]}'],
    'conditions': null,
    'allergens': [for (final allergen in allergens) allergen.wire]..sort(),
  });
}
