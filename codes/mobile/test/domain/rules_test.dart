import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/masking.dart';
import 'package:pathya/domain/server_address.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/words_bn.dart';
import 'package:pathya/generated/words_en.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/language.dart';

void main() {
  test('a named text stays as it is, a named number and everything by place take Bangla digits', () {
    expect(fill('{name}: {count}', {'name': 'B12', 'count': 3}, isBangla: true), 'B12: ৩');
    expect(fill('{0} of {1}', ['12', 7], isBangla: true), '১২ of ৭');
    expect(fill('{0} {1}', [1], isBangla: false), '1 {1}');
  });

  test('both languages have the same words, and a word nobody wrote shows its key', () {
    expect(banglaWords.keys.toSet(), englishWords.keys.toSet());
    expect(translator(englishWords, Language.en)('nav.foods'), 'Foods');
    expect(translator(englishWords, Language.en)('nav.gone'), 'nav.gone');
  });

  test('the clock names the part of the day first in Bangla', () {
    expect(clock('13:30', isBangla: false), '1:30 pm');
    expect(clock('00:05', isBangla: false), '12:05 am');
    expect(clock('13:30', isBangla: true), 'দুপুর ১:৩০');
    expect(clock('04:15', isBangla: true), 'ভোর ৪:১৫');
  });

  test('plain http reaches only this machine or a private address, and only where the build allows it', () {
    for (final (typed, wanted) in [
      ('localhost:8110', 'http://localhost:8110'),
      ('192.168.0.5:8110', 'http://192.168.0.5:8110'),
      ('pathya.example', 'https://pathya.example'),
      ('https://pathya.example/', 'https://pathya.example'),
      ('http://pathya.example', null),
      ('http://8.8.8.8', null),
      ('http://192.168.0.999', null),
      ('https://a.example/path', null),
      ('https://user@a.example', null),
      ('javascript:alert(1)', null),
      ('', null),
    ]) {
      expect(cleanAddress(typed, allowsPlain: true), wanted, reason: typed);
    }
    expect(cleanAddress('http://localhost:8110', allowsPlain: false), isNull);
    expect(cleanAddress('localhost:8445', allowsPlain: false), 'https://localhost:8445');
  });

  test('secrets are always masked, health until it is asked for', () {
    final body = {
      'password': 'x',
      'items': [
        {
          'session_token': 'y',
          'conditions': ['diabetes'],
          'slug': 'rice',
        },
      ],
    };
    expect(masked(body), {
      'password': mask,
      'items': [
        {'session_token': mask, 'conditions': mask, 'slug': 'rice'},
      ],
    });
    expect((masked(body, showsHealth: true)! as Map)['password'], mask);
  });
}
