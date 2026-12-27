import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/debug/frames.dart';
import 'package:pathya/debug/servers.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/state/server.dart';

Call callOf(Object? answer, {int status = 200, Map<String, String> sent = const {}, String failure = ''}) => Call(
  at: DateTime(2026, 12, 26, 22, 40),
  method: 'GET',
  address: Uri.parse("http://localhost:8110/api/v1/foods?q=it's"),
  path: '/foods',
  took: const Duration(milliseconds: 120),
  sent: sent,
  status: status,
  got: const {'x-request-id': '5ec199c9-5cb1', 'set-cookie': 'pathya_session=abc'},
  answer: utf8.encode(answer is String ? answer : jsonEncode(answer)),
  failure: failure,
);

void main() {
  test('an answer hides secrets always, and health until it is asked for', () {
    final call = callOf({'token': 'abc', 'condition': 'diabetes', 'name': 'ভাত'});
    final shut = shownAnswer(call, showsHealth: false);
    expect(shut, allOf(contains('ভাত'), isNot(contains('abc')), isNot(contains('diabetes'))));
    expect(shownAnswer(call, showsHealth: true), allOf(contains('diabetes'), isNot(contains('abc'))));
    expect(shownHeaders(call.got)['set-cookie'], '[masked]');
  });

  test('an answer that is not JSON is only counted, a very long one is cut', () {
    expect(shownAnswer(callOf('<html>token=abc'), showsHealth: true), 'not JSON, 15 bytes');
    expect(shownAnswer(callOf({'text': 'x' * 30000}), showsHealth: false), allOf(hasLength(lessThan(20100)), contains('… cut, ')));
  });

  test('the curl can be pasted into a terminal and never holds the session', () {
    final curl = curlOf(callOf(const {}, sent: {'Authorization': 'Bearer abc', 'accept-language': 'bn'}));
    expect(curl, isNot(contains('abc')));
    expect(curl, contains(r'-H "Authorization: Bearer $PATHYA_TOKEN"'));
    expect(curl, contains(r"it'\''s"));
    expect(curl, contains("-H 'accept-language: bn'"));
  });

  test('the last hundred calls stay, and the button knows when the last one failed', () {
    final store = CallStore();
    for (var number = 0; number < 120; number += 1) {
      store.add(callOf(const {}));
    }
    expect((store.calls.length, store.isInTrouble), (100, false));
    store.add(callOf(const {}, failure: '/foods.reason'));
    expect(store.isInTrouble, true);
  });

  test('slow frames are counted', () {
    final frames = FrameWatch()
      ..note((const Duration(milliseconds: 4), const Duration(milliseconds: 5)))
      ..note((const Duration(milliseconds: 30), const Duration(milliseconds: 5)));
    expect((frames.count.all, frames.count.slow, frames.count.worst), (2, 1, const Duration(milliseconds: 30)));
  });

  test('the score is the one of PageSpeed: 90 at the good step, 50 at the poor one', () {
    expect(scoreOf(400, good: 400, poor: 1500), 90);
    expect(scoreOf(1500, good: 400, poor: 1500), 50);
    expect(scoreOf(0, good: 400, poor: 1500), 100);
    expect(scoreOf(100000, good: 400, poor: 1500), 0);
    Measure of(double value, int weight) => Measure(name: '', value: value, shown: '', good: 400, poor: 1500, weight: weight, advice: '');
    expect(totalOf([of(400, 3), of(1500, 1)]), 80);
    expect(totalOf([]), 0);
  });

  group('the server', () {
    late Directory folder;
    late HttpServer server;
    late ProviderContainer container;
    var answer = <String, Object?>{};

    setUp(() async {
      folder = Directory.systemTemp.createTempSync('pathya-test');
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((request) {
        request.response.write(jsonEncode(answer));
        request.response.close();
      });
      container = ProviderContainer(
        overrides: [
          buildProvider.overrideWithValue(const Build(variant: Variant.debug, server: 'http://localhost:8100', version: '0.1.0')),
          serverNotesProvider.overrideWithValue(ServerNotes(file: File('${folder.path}/servers'))),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await server.close(force: true);
      folder.deleteSync(recursive: true);
    });

    test('stays where it is when the address is not allowed, silent, or not Pathya', () async {
      final servers = container.read(debugServersProvider.notifier);
      expect(await servers.move('http://example.com'), contains('Not an address'));
      expect(await servers.move('http://127.0.0.1:1'), contains('does not answer'));
      answer = {'hello': 'there'};
      expect(await servers.move('127.0.0.1:${server.port}'), contains('another version'));
      expect(container.read(debugServersProvider), ['http://localhost:8100']);
    });

    test('moves once Pathya has answered, and remembers where it was', () async {
      answer = {
        for (final list in ['countries', 'conditions', 'categories', 'meal_slots', 'modes', 'subcategories', 'age_groups', 'genders', 'verdicts', 'allergens'])
          list: <Object?>[],
        'locale': 'en',
        'can_mail': false,
        'counting': {'is_on': true, 'passes_to': null},
        'front': {'foods': 341, 'recipes': 56, 'in_season': 7},
      };
      final here = 'http://127.0.0.1:${server.port}';
      expect(await container.read(debugServersProvider.notifier).move(here), isNull);
      expect(container.read(debugServersProvider), [here, 'http://localhost:8100']);
      expect(ServerNotes(file: File('${folder.path}/servers')).read(built: 'http://localhost:8100'), [here, 'http://localhost:8100']);
    });

    test('a file somebody else wrote cannot send the app to a plain public address', () {
      File('${folder.path}/servers').writeAsStringSync('http://localhost:8100\nhttp://example.com\nhttp://192.168.0.5:8110');
      expect(container.read(debugServersProvider), ['http://192.168.0.5:8110', 'http://localhost:8100']);
    });

    test('an app built for another address starts there, not where the last one was', () {
      File('${folder.path}/servers').writeAsStringSync('http://localhost:9999\nhttp://192.168.0.5:8110');
      expect(container.read(debugServersProvider), ['http://localhost:8100']);
      File('${folder.path}/servers').writeAsStringSync('');
      expect(ServerNotes(file: File('${folder.path}/servers')).read(built: 'x'), isEmpty);
    });
  });
}
