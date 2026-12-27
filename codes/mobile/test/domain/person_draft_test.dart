import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/person_draft.dart';
import 'package:pathya/domain/treat.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/words_en.dart';
import 'package:pathya/shared/reading.dart';

import '../infra/phone.dart';

PersonDto _person(Map<String, Object?> change) =>
    PersonDto.read({...(fixture('people')! as List<Object?>).first! as Map<String, Object?>, ...change}, 'person');

PersonDraft _draft([Map<String, Object?> change = const {}, bool isBangla = true]) => PersonDraft.of(_person(change), isBangla: isBangla);

const _all = {
  'height_cm': 158,
  'waist_cm': 88,
  'sleep_hours': 6.5,
  'activity': 'light',
  'budget': 'low',
  'place': 'bd-dhaka',
  'country': 'BD',
  'mode': 'ramadan',
  'allergies': ['prawn paste', 'penicillin'],
  'surgeries': ['gall bladder 2015'],
  'allergens': ['milk', 'egg'],
};

void main() {
  test('a form that is saved unchanged takes nothing away from the person', () {
    final person = _person(_all);
    final body = PersonDraft.of(person, isBangla: true).body.toJson();
    for (final MapEntry(key: field, value: value) in _all.entries) {
      expect(body[field], value, reason: field);
    }
    expect([body['name'], body['relation'], body['birth_year'], body['gender']], [person.name, 'me', 1981, 'female']);
    expect(body['conditions'], [
      {'slug': 'diabetes', 'diagnosed_year': null},
      {'slug': 'hypertension', 'diagnosed_year': null},
    ]);
  });

  test('numbers may be typed with Bangla digits and with a comma', () {
    final draft = _draft()
      ..height = '১৬০'
      ..sleep = '৭,৫'
      ..birthYear = ' ১৯৮২ '
      ..conditions['diabetes'] = '২০১৪';
    expect(draft.faults(thisYear: 2026), isEmpty);
    final body = draft.body;
    expect([body.heightCm, body.sleepHours, body.birthYear, body.conditions.first.diagnosedYear], [160, 7.5, 1982, 2014]);
  });

  test('every fault is named by the server\'s field and said with a word that exists', () {
    final draft = _draft()
      ..name = ' '
      ..birthYear = '81'
      ..height = '16'
      ..waist = 'x'
      ..sleep = '25'
      ..conditions['diabetes'] = '3014';
    final faults = draft.faults(thisYear: 2026);
    expect(faults.keys, unorderedEquals(['name', 'birth_year', 'conditions', 'height_cm', 'waist_cm', 'sleep_hours']));
    expect(englishWords.keys, containsAll(faults.values));
  });

  test('knows whether something was changed, not in which order it was pressed', () {
    final draft = _draft(_all);
    final before = draft.mark;
    draft.allergens
      ..remove(Allergen.milk)
      ..add(Allergen.milk);
    draft.conditions
      ..remove('diabetes')
      ..['diabetes'] = '';
    expect(draft.mark, before);
    draft.height = '158x';
    expect(draft.mark, isNot(before));
    draft
      ..height = _draft(_all).height
      ..conditions['gout'] = '';
    expect(draft.mark, isNot(before));
  });

  test('a pregnancy belongs to a woman, and a choice we do not know is never written back', () {
    final draft = _draft({'pregnancy': 'pregnant'});
    expect(draft.body.pregnancy, Pregnancy.pregnant);
    draft.gender = Gender.male;
    expect(draft.body.pregnancy, Pregnancy.none);
    expect(
      [
        draft.isBeyondUs,
        _draft({'activity': 'olympic'}).isBeyondUs,
      ],
      [false, true],
    );
    expect(PersonDraft.of(null, isBangla: true).body.relation, isNot(Kinship.me));
  });

  group('the treat day', () {
    TreatDayDto treat([Map<String, Object?> change = const {}]) =>
        TreatDayDto.read({...readObject(readObject(fixture('plan'), 'plan')['treat'], 'treat'), ...change}, 'treat');
    const asks = [
      {'basis': 'condition', 'key': 'diabetes', 'name': 'Diabetes'},
    ];

    test('runs once it is on and the doctor was asked by whoever has a reason to', () {
      expect(isTreatOpen(treat()), isTrue);
      expect(isTreatOpen(treat({'on': false})), isFalse);
      expect(isTreatOpen(treat({'ask_first': asks})), isFalse);
      expect(isTreatOpen(treat({'ask_first': asks, 'asked': true})), isTrue);
      expect(isTreatOpen(treat({'needs_birth_year': true})), isFalse);
    });

    test('one change keeps the rest, and off is told as no weekday', () {
      expect(treatChoice(treat(), meal: TreatMeal.dinner).toJson(), {'weekday': 5, 'meal': 'dinner', 'dish': null, 'asked': false});
      expect(treatChoice(treat({'asked': true}), isOff: true).toJson(), {'weekday': null, 'meal': 'lunch', 'dish': null, 'asked': true});
    });

    test('one reason for all is named, several are not repeated', () {
      String line(List<List<String>> reasons) =>
          uncheckedLine((key, [values]) => '$key $values', [for (final (at, names) in reasons.indexed) TreatUncheckedDto(name: 'food$at', conditions: names)]);
      expect(line([]), '');
      expect(
        line([
          ['gout'],
          ['gout'],
        ]),
        'treat.uncheckedLead {list: gout, foods: food0, food1}',
      );
      expect(
        line([
          ['gout'],
          ['asthma'],
        ]),
        'treat.uncheckedMany {foods: food0, food1}',
      );
    });
  });
}
