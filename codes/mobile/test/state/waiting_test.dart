import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/waiting.dart';

import '../infra/phone.dart';

const LogDay _day = (person: 92, day: '2026-12-27');

WaitingMeal _meal(String key) =>
    WaitingMeal(key: key, person: _day.person, day: _day.day, name: 'Rice pudding', food: 'rice', meal: MealTime.lunch, grams: 150, kcal: 180);

/// A server with a meal log: it makes a change once, however often it is sent.
class _Server {
  bool isUp = true;
  int refuses = 0;
  final List<Request> asked = [];
  final Map<String, int> made = {};
  final Set<int> removed = {};

  Iterable<Request> get sent => asked.where((request) => request.method != 'GET');

  Future<Response> call(Request request) async {
    asked.add(request);
    if (!isUp) throw ClientException('gone');
    final path = request.url.path;
    if (!path.contains('/meals')) return jsonAnswer(fixture('me'));
    if (request.method == 'POST') {
      if (refuses != 0) {
        return jsonAnswer({
          'error': 'validation failed',
          'code': 'validation_failed',
          'fields': {'food': 'unknown food'},
        }, status: refuses);
      }
      return jsonAnswer({'id': made.putIfAbsent(request.headers['idempotency-key']!, () => 900 + made.length)}, status: 201);
    }
    if (request.method == 'DELETE') {
      removed.add(int.parse(path.split('/').last));
      return Response('', 204);
    }
    final log = fixture('day_log')! as Map<String, Object?>;
    final entries = log['entries']! as List<Object?>;
    final first = entries.first! as Map<String, Object?>;
    return jsonAnswer({
      ...log,
      'entries': [
        ...entries,
        for (final id in made.values)
          if (!removed.contains(id)) {...first, 'id': id},
      ],
    });
  }
}

ProviderContainer _app(Phone phone, _Server server) => ProviderContainer.test(overrides: onPhone(phone, answer: server.call))
  ..listen(waitingProvider, (_, _) {})
  ..listen(refusedProvider, (_, _) {})
  ..listen(loggedFoodsProvider(_day), (_, _) {})
  ..listen(dayLogProvider(_day), (_, _) {}, onError: (_, _) {});

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  late RealPhone real;
  late _Server server;
  setUp(() async {
    real = RealPhone();
    server = _Server();
    await real.open(); // the first opening of all empties the Keychain
    real.store.held['session'] = keptSession();
  });

  test('a meal logged without a connection outlives a closed app and is made once', () async {
    server.isUp = false;
    final app = _app(await real.open(), server);
    await app.read(waitingProvider.notifier).add(_meal('key-1'));
    await _settle();
    expect(app.read(loggedFoodsProvider(_day)).single.isWaiting, isTrue);
    expect(app.read(unsentProvider), 1);
    expect(real.store.held, contains('waiting'));
    expect(real.readable, isNot(contains('Rice pudding')));
    app.dispose();

    server.isUp = true;
    final again = _app(await real.open(), server);
    await _settle();
    expect(server.made.keys, ['key-1']);
    expect(again.read(unsentProvider), 0);
    expect(again.read(waitingProvider).value, isEmpty);
    expect(again.read(loggedFoodsProvider(_day)).where((food) => food.entry == 900), hasLength(1));
  });

  test('every try of one change carries the same key', () async {
    final app = _app(await real.open(), server);
    await _settle();
    server.isUp = false;
    await app.read(waitingProvider.notifier).add(_meal('key-1'));
    await _settle();
    server.isUp = true;
    await app.read(waitingProvider.notifier).send();
    await _settle();
    final keys = {for (final request in server.sent) request.headers['idempotency-key']};
    expect(keys, {'key-1'});
    expect(server.made, hasLength(1));
    expect(jsonDecode(server.sent.last.body), {'food': 'rice', 'grams': 150, 'eaten_on': _day.day, 'meal': 'lunch'});
  });

  test('a removed food leaves the page at once and the server after it', () async {
    final app = _app(await real.open(), server);
    await _settle();
    final entry = app.read(dayLogProvider(_day)).shown!.entries.first.id.toInt();
    final food = app.read(loggedFoodsProvider(_day)).firstWhere((food) => food.entry == entry);
    server.isUp = false;
    await app.read(waitingProvider.notifier).remove(food, person: _day.person, day: _day.day);
    expect(app.read(loggedFoodsProvider(_day)).any((food) => food.entry == entry), isFalse);
    server.isUp = true;
    await app.read(waitingProvider.notifier).send();
    await _settle();
    expect(server.removed, {entry});
  });

  test('a meal taken away while it waits never reaches the server', () async {
    server.isUp = false;
    final app = _app(await real.open(), server);
    await app.read(waitingProvider.notifier).add(_meal('key-1'));
    await _settle();
    await app.read(waitingProvider.notifier).remove(app.read(loggedFoodsProvider(_day)).single, person: _day.person, day: _day.day);
    server
      ..isUp = true
      ..asked.clear();
    await app.read(waitingProvider.notifier).send();
    await _settle();
    expect(server.sent, isEmpty);
    expect(app.read(unsentProvider), 0);
  });

  test('what the server refuses is dropped and told; what it cannot take now waits', () async {
    final app = _app(await real.open(), server);
    await _settle();
    server.refuses = 422;
    await app.read(waitingProvider.notifier).add(_meal('key-1'));
    await _settle();
    expect(app.read(refusedProvider), (name: 'Rice pudding', why: 'unknown food'));
    expect(app.read(unsentProvider), 0);
    server.refuses = 503;
    await app.read(waitingProvider.notifier).add(_meal('key-2'));
    await _settle();
    expect(app.read(unsentProvider), 1);
  });

  test('signing out takes along what waits, and the next person does not send it', () async {
    server.isUp = false;
    final app = _app(await real.open(), server);
    await app.read(waitingProvider.notifier).add(_meal('key-1'));
    await _settle();
    await app.read(sessionProvider.notifier).signOut();
    await _settle();
    expect(real.store.held.keys, isNot(contains('waiting')));
    expect(app.read(unsentProvider), 0);
    server.isUp = true;
    await app.read(waitingProvider.notifier).send();
    expect(server.made, isEmpty);
  });
}
