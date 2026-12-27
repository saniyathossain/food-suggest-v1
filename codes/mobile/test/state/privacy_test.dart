import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/config/trap.dart';
import 'package:pathya/domain/links.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/guard.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/counts_answer.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/notices.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';

import '../infra/phone.dart';

Object _given({String? seal}) => {
  'token': 'new-token',
  'expires_at': DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000,
  'seal': seal,
  'me': fixture('me'),
};

Object _config({String rooted = 'warn', bool isCounting = false, bool hasScreens = false, String? passesTo}) => {
  ...fixture('config')! as Map<String, Object?>,
  'security': {'lock_after_minutes': 5, 'rooted': rooted},
  'counting': {'is_on': isCounting, 'screens': hasScreens, 'batch': 20, 'every_seconds': 120, 'keep': 300},
  'passes_to': passesTo,
};

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  late RealPhone real;
  late List<Request> asked;
  var config = _config();
  setUp(() {
    real = RealPhone();
    asked = [];
    config = _config();
  });

  Future<Response> server(Request request) async {
    asked.add(request);
    return switch (request.url.path.replaceFirst('/api/v1', '')) {
      '/app/config' => jsonAnswer(config),
      '/bootstrap' => jsonAnswer(fixture('bootstrap')),
      '/foods/rice' => jsonAnswer(fixture('food')),
      '/conditions/diabetes' => jsonAnswer(fixture('condition')),
      '/auth/token' => jsonAnswer(_given(seal: 'v1:sealed')),
      '/auth/me' => jsonAnswer(fixture('me')),
      '/auth/logout' || '/app/events' || '/me' => Response('', 204),
      _ => jsonAnswer({'error': 'not found', 'code': 'not_found'}, status: 404),
    };
  }

  Future<ProviderContainer> open({Guard? guard}) async => ProviderContainer.test(
    overrides: onPhone(await real.open(), answer: server, guard: guard),
  )..listen(sessionProvider, (_, _) {});

  test('which illness somebody read about lies only in the Keychain, and no opened page is left after signing out', () async {
    final app = await open();
    final keeper = app.read(sessionProvider.notifier);
    await keeper.signIn(email: 'somebody@example.test', password: 'a password');
    app
      ..listen(conditionProvider('diabetes'), (_, _) {}, onError: (_, _) {})
      ..listen(foodProvider('rice'), (_, _) {}, onError: (_, _) {})
      ..listen(startProvider, (_, _) {}, onError: (_, _) {});
    await until(
      () => real.readable.contains('foods%2Frice') && real.readable.contains('bootstrap') && real.store.held.keys.any((name) => name.contains('/conditions/')),
    );
    expect(real.store.held.keys.where((name) => name.contains('/conditions/diabetes')), hasLength(1));
    // the server is not told who reads it
    expect(asked.singleWhere((request) => request.url.path.endsWith('/conditions/diabetes')).headers.containsKey('authorization'), isFalse);
    expect(real.readable, isNot(contains('conditions%2Fdiabetes')));
    expect((real.readable.contains('foods%2Frice'), real.readable.contains('bootstrap')), (true, true));
    app.dispose();

    final next = await open();
    await next.read(sessionProvider.notifier).signOut();
    await _settle();
    expect((real.readable.contains('foods%2Frice'), real.readable.contains('bootstrap')), (false, true));
    expect(real.store.held.keys, unorderedEquals(['device', 'seal']));
  });

  test('a session left to be ended names nobody', () async {
    final app = ProviderContainer.test(
      overrides: onPhone(await real.open(), answer: (request) => request.url.path.endsWith('/auth/logout') ? throw ClientException('gone') : server(request)),
    )..listen(sessionProvider, (_, _) {});
    await app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'a password');
    await app.read(sessionProvider.notifier).signOut();
    expect(jsonDecode(real.store.held['leaving']!), {'token': 'new-token', 'server': 'https://pathya.example'});
  });

  test('the seal of this phone goes with the next sign-in and nowhere else, and leaves with a deleted account', () async {
    final app = await open();
    final keeper = app.read(sessionProvider.notifier);
    await keeper.signIn(email: 'somebody@example.test', password: 'a password');
    await keeper.signOut();
    asked.clear();
    await keeper.signIn(email: 'somebody@example.test', password: 'a password');
    await _settle();
    expect(
      [
        for (final request in asked)
          if (request.body.contains('v1:sealed')) request.url.path,
      ],
      ['/api/v1/auth/token'],
    );
    await keeper.deleteAccount('a password');
    await _settle();
    expect(real.store.held.keys, ['device']);
  });

  test('on a rooted phone the person is told, and signed out only where the server asks for that', () async {
    final app = await open(guard: QuietGuard(state: PhoneState.opened));
    await app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'a password');
    app
      ..listen(watchmanProvider, (_, _) {})
      ..listen(noticeProvider, (_, _) {});
    await _settle();
    expect((app.read(noticeProvider)?.kind, app.read(sessionProvider) != null), (NoticeKind.rooted, true));
    app.read(noticeProvider.notifier).putAway();
    expect(app.read(noticeProvider), isNull);

    config = _config(rooted: 'no_personal_data');
    app.invalidate(configProvider);
    await _settle();
    expect((app.read(noticeProvider)?.kind, app.read(sessionProvider)), (NoticeKind.closed, null));
    expect(real.store.held.keys, unorderedEquals(['device', 'seal']));
  });

  test('counts leave the phone only when the server counts, and hold nothing but a kind and a number', () async {
    for (final isCounting in [false, true]) {
      config = _config(isCounting: isCounting);
      final app = await open(guard: QuietGuard(state: PhoneState.opened));
      app.listen(watchmanProvider, (_, _) {});
      await app.read(configProvider.future);
      await _settle();
      asked.clear();
      await app.read(counterProvider).send();
      expect(asked, hasLength(isCounting ? 1 : 0));
      if (!isCounting) continue;
      expect(asked.single.headers.keys, isNot(contains('authorization')));
      expect(asked.single.headers.keys, isNot(contains('x-device-id')));
      expect(jsonDecode(asked.single.body), {
        'platform': 'ios',
        'version': '0.1.0',
        'events': [
          {'name': 'opened', 'screen': null, 'grade': null, 'count': 1},
          {'name': 'rooted', 'screen': null, 'grade': null, 'count': 1},
        ],
        'visit': null,
      });
    }
  });

  test('pages are counted by their kind, and only where the server asks for it', () async {
    for (final hasScreens in [false, true]) {
      config = _config(isCounting: true, hasScreens: hasScreens);
      final app = await open();
      await app.read(configProvider.future);
      app.read(counterProvider).noteScreen(AppScreen.condition);
      asked.clear();
      await app.read(counterProvider).send();
      expect(asked, hasLength(hasScreens ? 1 : 0));
      if (hasScreens) expect(asked.single.body, allOf(contains('"screen":"condition"'), isNot(contains('diabetes'))));
    }
  });

  test('the number of a visit goes along only after a yes, and the answer holds for the service it was given for', () async {
    Future<Object?> visitAfter(void Function(CountsAnswerKeeper keeper) answer, {String? passesTo = 'Google Analytics'}) async {
      config = _config(isCounting: true, passesTo: passesTo);
      final app = await open();
      await app.read(configProvider.future);
      app.listen(countsAnswerProvider, (_, _) {});
      answer(app.read(countsAnswerProvider.notifier));
      app.read(counterProvider).note(AppEventKind.opened);
      asked.clear();
      await app.read(counterProvider).send();
      final visit = (jsonDecode(asked.single.body) as Map<String, Object?>)['visit'];
      app.dispose();
      return visit;
    }

    expect(await visitAfter((_) {}), isNull);
    expect(await visitAfter((keeper) => keeper.answer(isYes: false)), isNull);
    expect(await visitAfter((keeper) => keeper.answer(isYes: true)), matches(r'^\d+\.\d+$'));
    // kept for the next start, but not for another service, nor when the server passes nothing on
    expect(await visitAfter((_) {}), isNotNull);
    expect(await visitAfter((_) {}, passesTo: 'Somebody else'), isNull);
    expect(await visitAfter((_) {}, passesTo: null), isNull);
  });

  test('what an app that was taken apart gives away is never called by the app', () async {
    final app = await open();
    for (final path in trapPaths) {
      await expectLater(app.read(apiProvider).get(path, language: 'en', read: readNothing), throwsStateError);
    }
    expect(asked.where((request) => request.url.path.contains('internal')), isEmpty);
  });

  test('a picture comes from our own server or not at all', () {
    const server = 'https://pathya.example';
    expect(pictureAddress(server, '/media/9?w=320'), 'https://pathya.example/media/9?w=320');
    for (final odd in [
      null,
      '',
      'media/9',
      '@evil.example/x',
      '.evil.example/x',
      '//evil.example/x',
      '/\\evil.example',
      ':8443/x',
      '/ a',
      'https://evil.example/x',
    ]) {
      expect(pictureAddress(server, odd), isNull, reason: '$odd');
    }
  });
}
