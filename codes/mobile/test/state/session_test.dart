import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/put_away.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';

import '../infra/phone.dart';

const _name = 'Rafia Test';

typedef _Answer = FutureOr<Response> Function(Request request);

Object _given(String token) => {
  'token': token,
  'expires_at': DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000,
  'seal': null,
  'me': fixture('me'),
};

/// The server of these tests: it knows the made-up person, and [other] answers first where it wants to.
Future<Response> Function(Request) _server(List<Request> asked, {Map<String, _Answer> other = const {}}) => (request) async {
  asked.add(request);
  final path = request.url.path.replaceFirst('/api/v1', '');
  if (other[path] case final _Answer answer) return answer(request);
  return switch (path) {
    '/auth/token' => jsonAnswer(_given('new-token')),
    '/auth/me' => jsonAnswer(fixture('me')),
    '/auth/logout' => Response('', 204),
    '/me/plan' => jsonAnswer(fixture('plan')),
    '/me/profiles' => jsonAnswer(fixture('people')),
    _ => jsonAnswer({'error': 'not found', 'code': 'not_found'}, status: 404),
  };
};

ProviderContainer _app(Phone phone, Future<Response> Function(Request) server) {
  final app = ProviderContainer.test(overrides: onPhone(phone, answer: server))..listen(sessionProvider, (_, _) {});
  return app;
}

Future<void> _settle() async {
  for (var turn = 0; turn < 20; turn += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('signing in keeps the session in the Keychain only, and the phone still knows it after a restart', () async {
    final real = RealPhone();
    final asked = <Request>[];
    final app = _app(await real.open(), _server(asked));
    await app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'a password');
    await app.read(ownPlanProvider.future);
    await _settle();

    expect(app.read(sessionProvider)?.token, 'new-token');
    expect(asked.first.headers['x-device-id'], isNotEmpty);
    expect(asked.first.headers.containsKey('authorization'), isFalse);
    expect(asked.last.headers['authorization'], 'Bearer new-token');
    expect(real.store.held.keys, containsAll(['device', 'session', 'copy bn /me/plan']));
    // nothing of the person lies where a backup or another app could read it
    for (final secret in ['new-token', 'somebody@example.test', _name, 'diabetes', '/me/plan']) {
      expect(real.readable, isNot(contains(secret)));
      expect(real.store.held['copy bn /me/plan'], isNot(contains(secret)));
    }

    final again = _app(await real.open(), _server([]));
    expect(again.read(sessionProvider)?.token, 'new-token');
  });

  test('signing out forgets everything at once, and what comes in late is not written', () async {
    final real = RealPhone();
    final late = Completer<Response>();
    final asked = <Request>[];
    final app = _app(await real.open(), _server(asked, other: {'/me/plan': (_) => late.future}));
    final keeper = app.read(sessionProvider.notifier);
    await keeper.signIn(email: 'somebody@example.test', password: 'a password');
    await app.read(peopleProvider.future);
    app.listen(ownPlanProvider, (_, _) {}, onError: (_, _) {});
    await _settle();
    expect(real.store.held.keys, contains('copy bn /me/profiles'));

    await keeper.signOut();
    late.complete(jsonAnswer(fixture('plan')));
    await _settle();
    expect(app.read(sessionProvider), isNull);
    expect(real.store.held.keys, ['device']);
    final leaving = asked.lastWhere((request) => request.url.path.endsWith('/auth/logout'));
    expect(leaving.headers['authorization'], 'Bearer new-token');
    // and with nobody signed in, nothing personal is asked for
    expect(asked.where((request) => request.url.path.contains('/me/') && !request.headers.containsKey('authorization')), isEmpty);
  });

  test('signing out without a connection ends the session on the server at the next start', () async {
    final real = RealPhone();
    final app = _app(await real.open(), _server([], other: {'/auth/logout': (_) => throw ClientException('no way')}));
    await app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'a password');
    await app.read(sessionProvider.notifier).signOut();
    expect(real.store.held.keys, unorderedEquals(['device', 'leaving']));

    final asked = <Request>[];
    final next = _app(await real.open(), _server(asked));
    expect(next.read(sessionProvider), isNull);
    await _settle();
    expect(asked.map((request) => request.url.path), ['/api/v1/auth/logout']);
    expect(asked.single.headers['authorization'], 'Bearer new-token');
    expect(real.store.held.keys, ['device']);
  });

  test('a session the server no longer knows ends here, and the person is told', () async {
    final real = RealPhone();
    real.store.held['session'] = keptSession();
    await real.open(); // the first start of an installed app empties the Keychain
    real.store.held['session'] = keptSession();
    final app = _app(
      await real.open(),
      _server(
        [],
        other: {
          '/me/plan': (_) => jsonAnswer({'error': 'unauthorized', 'code': 'unauthorized'}, status: 401),
        },
      ),
    );
    expect(app.read(sessionProvider), isNotNull);
    app.listen(ownPlanProvider, (_, _) {}, onError: (_, _) {});
    await _settle();
    expect((app.read(sessionProvider), app.read(endedProvider)), (null, true));
    expect(real.store.held.keys, ['device']);
  });

  test('a phone on which the app was installed again starts empty', () async {
    final real = RealPhone();
    real.store.held.addAll({'session': keptSession(), 'copy bn /me/plan': 'x', 'device': 'old'});
    final phone = await real.open();
    expect(phone.takeSession(), isNull);
    expect(real.store.held.keys, ['device']);
    expect(phone.device, isNot('old'));
  });

  test('a token goes to nobody but the server that gave it, and not once it has run out', () {
    final now = DateTime.now();
    expect(Session.of(keptSession(), server: 'https://pathya.example', now: now)?.token, 'token-of-the-test');
    expect(Session.of(keptSession(), server: 'https://other.example', now: now), isNull);
    expect(
      Session.of(
        keptSession(left: const Duration(seconds: -1)),
        server: 'https://pathya.example',
        now: now,
      ),
      isNull,
    );
    for (final broken in [
      '',
      '{}',
      'nothing',
      jsonEncode({'token': 1}),
    ]) {
      expect(Session.of(broken, server: 'https://pathya.example', now: now), isNull);
    }
  });

  test('moving to another server takes the person off the phone', () async {
    final real = RealPhone();
    await real.open();
    real.store.held['session'] = keptSession();
    final phone = await real.open();
    final server = NotifierProvider<_Chosen, String>(_Chosen.new);
    final asked = <Request>[];
    final app = ProviderContainer.test(
      overrides: [
        ...onPhone(phone, answer: _server(asked)),
        serverProvider.overrideWith((ref) => ref.watch(server)),
      ],
    )..listen(sessionProvider, (_, _) {});
    expect(app.read(sessionProvider), isNotNull);
    await _settle();
    asked.clear();
    app.read(server.notifier).move('https://other.example');
    expect(app.read(sessionProvider), isNull);
    await _settle();
    expect(real.store.held.keys, ['device']);
    expect(asked.where((request) => request.headers.containsKey('authorization')), isEmpty);
  });

  test('a wrong password says why in the server\'s words, and leaves nobody signed in', () async {
    final real = RealPhone();
    final refusal = {
      'error': 'validation failed',
      'code': 'validation_failed',
      'fields': {'email': 'ইমেইল বা পাসওয়ার্ড ঠিক নেই'},
    };
    final app = _app(await real.open(), _server([], other: {'/auth/token': (_) => jsonAnswer(refusal, status: 422)}));
    await expectLater(
      app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'wrong'),
      throwsA(isA<ApiError>().having((error) => error.fields['email'], 'email', contains('ঠিক নেই'))),
    );
    expect((app.read(sessionProvider), app.read(endedProvider)), (null, false));
  });

  test('a notice about fasting that was put away stays away, in the Keychain, until sign-out', () async {
    final real = RealPhone();
    final app = _app(await real.open(), _server([]));
    await app.read(sessionProvider.notifier).signIn(email: 'somebody@example.test', password: 'a password');
    app.listen(putAwayProvider, (_, _) {});
    await app.read(putAwayProvider.future);
    app.read(putAwayProvider.notifier).add('fasting 1 1448');
    await _settle();
    expect(real.store.held['put away'], 'fasting 1 1448');
    expect(real.readable, isNot(contains('fasting')));
    await app.read(sessionProvider.notifier).signOut();
    expect(await app.read(putAwayProvider.future), isEmpty);
  });

  test('the tier says what the person may see', () {
    final session = Session.of(keptSession(), server: 'https://pathya.example', now: DateTime.now())!;
    expect((session.has(FeatureKey.mealLog), session.has(FeatureKey.unknown)), (true, false));
  });
}

class _Chosen extends Notifier<String> {
  @override
  String build() => 'https://pathya.example';

  void move(String server) => state = server;
}
