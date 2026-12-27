import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

import '../infra/phone.dart';

Object _given(String token) => {
  'token': token,
  'expires_at': DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000,
  'seal': null,
  'me': fixture('me'),
};

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 200));

void main() {
  late RealPhone real;
  setUp(() => real = RealPhone());

  test('what the last person saw is never shown to the next one, not even when the server fails them', () async {
    var isBroken = false;
    final app = ProviderContainer.test(
      overrides: onPhone(
        await real.open(),
        answer: (request) async => switch (request.url.path.replaceFirst('/api/v1', '')) {
          '/auth/token' => jsonAnswer(_given(isBroken ? 'second' : 'first')),
          '/auth/me' => jsonAnswer(fixture('me')),
          '/me/plan' when !isBroken => jsonAnswer(fixture('plan')),
          _ => jsonAnswer({'error': 'broken', 'code': 'internal'}, status: 500),
        },
      ),
    )..listen(ownPlanProvider, (_, _) {});
    final keeper = app.read(sessionProvider.notifier);
    await keeper.signIn(email: 'one@example.test', password: 'a password');
    await until(() => app.read(ownPlanProvider).shown != null);
    expect(app.read(ownPlanProvider).shown, isNotNull);
    await keeper.signOut();
    await _settle();
    expect(app.read(ownPlanProvider).shown, isNull);
    isBroken = true;
    await keeper.signIn(email: 'two@example.test', password: 'a password');
    await _settle();
    expect(app.read(ownPlanProvider).shown, isNull);
  });

  test('an answer in the other language does not stand in for one that failed', () async {
    final app = ProviderContainer.test(
      overrides: onPhone(
        await real.open(),
        answer: (request) async => request.url.queryParameters['lang'] == 'en' ? jsonAnswer(fixture('plan')) : throw ClientException('gone'),
      ),
    );
    final plan = FutureProvider<Object>((ref) => kept(ref, '/x', read: (json, _) => json!), retry: (count, error) => null);
    app.listen(plan, (_, _) {});
    app.read(preferencesProvider.notifier).speak(Language.en);
    await _settle();
    expect(app.read(plan).shown, isNotNull);
    app.read(preferencesProvider.notifier).speak(Language.bn);
    await _settle();
    expect(app.read(plan).shown, isNull);
  });

  test('a new day takes the place of the last one in the Keychain', () async {
    await real.open(); // the first opening of all empties the Keychain
    real.store.held['session'] = keptSession();
    for (final day in ['2026-12-26', '2026-12-27', '2026-12-28']) {
      final app = ProviderContainer.test(
        overrides: [
          ...onPhone(await real.open(), answer: (request) async => jsonAnswer(fixture(request.url.path.endsWith('/range') ? 'weeks' : 'me'))),
          todayProvider.overrideWithValue(day),
        ],
      )..listen(weeksProvider(1), (_, _) {});
      await _settle();
      app.dispose();
    }
    expect(real.store.held.keys.where((name) => name.contains('meals/range')), hasLength(1));
  });

  test('public copies nobody has looked at for long are swept away, and the folder stays small', () async {
    final seen = Directory('${real.folder.path}/cache/seen')..createSync(recursive: true);
    final now = DateTime.now();
    File('${seen.path}/old').writeAsStringSync('x');
    File('${seen.path}/old').setLastModifiedSync(now.subtract(const Duration(days: 90)));
    for (var at = 0; at < 30; at += 1) {
      File('${seen.path}/big$at').writeAsBytesSync(List.filled(1 << 20, 1));
      File('${seen.path}/big$at').setLastModifiedSync(now.subtract(Duration(hours: at)));
    }
    final phone = await real.open();
    await phone.copies.sweep();
    final left = [for (final file in seen.listSync()) file.uri.pathSegments.last];
    expect(left, isNot(contains('old')));
    expect((left.contains('big0'), left.contains('big29'), left.length <= 20), (true, false, true));
  });
}
