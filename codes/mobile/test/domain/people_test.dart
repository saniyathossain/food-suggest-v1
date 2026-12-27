import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/forms.dart';
import 'package:pathya/domain/settings.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/words_bn.dart';
import 'package:pathya/generated/words_en.dart';
import 'package:pathya/shared/language.dart';

import '../infra/phone.dart';

const _meals = [MealHour(slug: 'breakfast', name: 'Breakfast', time: '07:30'), MealHour(slug: 'dinner', name: 'Dinner', time: '20:30')];

void main() {
  test('a form says what is wrong before anything is sent', () {
    expect([emailFault('a@b.co'), emailFault(' a@b.co '), emailFault('a@b'), emailFault('')], [null, null, 'auth.emailNeeded', 'auth.emailNeeded']);
    // an old password may be short: only a new one is measured
    expect(
      [passwordFault('short', isNew: false), passwordFault('short', isNew: true), passwordFault('', isNew: false)],
      [null, 'auth.passwordShort', 'auth.passwordNeeded'],
    );
    expect([nameFault(' '), nameFault('R')], ['auth.nameNeeded', null]);
    expect(
      [
        for (final year in ['', '1981', '১৯৮১', '2027', '1900', 'x']) birthYearFault(year, thisYear: 2026) == null,
      ],
      [true, true, true, false, false, false],
    );
    for (final word in ['auth.emailNeeded', 'auth.passwordShort', 'auth.passwordNeeded', 'auth.nameNeeded', 'account.wrong.birth_year']) {
      expect(englishWords, contains(word));
    }
  });

  test('versions are compared by number, and nonsense is never older', () {
    expect(
      [isOlder('0.9.0', '0.10.0'), isOlder('1.0.0', '1.0.0'), isOlder('1.0.1', '1.0.0'), isOlder('', '1.0.0'), isOlder('1.0.0', 'x')],
      [true, false, false, false, false],
    );
  });

  test('a setting of the server outside its bounds is dropped', () {
    final said = fixture('config')! as Map<String, Object?>;
    Settings withThat(Map<String, Object?> changed) => Settings.from(AppConfigDto.read({...said, ...changed}, 'config'));
    expect(withThat({'request_timeout_ms': 5000}).timeout, const Duration(seconds: 5));
    expect(withThat({'request_timeout_ms': 1}).timeout, const Duration(seconds: 15));
    expect(withThat({'request_timeout_ms': 9999999}).timeout, const Duration(seconds: 15));
    expect(withThat({'min_version': 'everything'}).leastVersion, '');
  });

  test('after the last meal of the day the next is tomorrow\'s first', () {
    final (noon, wait) = nextOf(_meals, DateTime.utc(2026, 12, 26, 12))!;
    expect((noon.slug, wait), ('dinner', 510));
    final (night, long) = nextOf(_meals, DateTime.utc(2026, 12, 26, 23, 30))!;
    expect((night.slug, long), ('breakfast', 480));
    expect(nextOf(const [], DateTime.utc(2026)), isNull);
  });

  test('the day is the one in Bangladesh, whatever the phone is set to', () {
    expect(dayOf(dhaka(DateTime.utc(2026, 12, 26, 18, 30))), '2026-12-27');
    expect((shifted('2026-12-31', 1), shifted('2026-03-01', -1)), ('2027-01-01', '2026-02-28'));
  });

  test('days are said as people say them', () {
    expect(fullDay(translator(englishWords, Language.en), '2026-12-26'), contains('Saturday'));
    expect(fullDay(translator(banglaWords, Language.bn), '2026-12-26'), 'শনিবার, ২৬ ডিসেম্বর');
    expect(briefDay(translator(banglaWords, Language.bn), '2026-12-26'), '২৬ ডিসে');
  });
}
