import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';

Api _api(Future<http.Response> Function(http.Request request) answer, [void Function(Call call)? onCall]) =>
    Api(server: 'https://pathya.example', version: '0.1.0', client: MockClient(answer), onCall: onCall);

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'x-request-id': '5ec199c9-5cb1'});

void main() {
  test('asks in the reader\'s language and reads what came', () async {
    final calls = <Call>[];
    late Uri asked;
    var agent = '';
    final api = _api((request) async {
      asked = request.url;
      agent = request.headers['user-agent'] ?? '';
      return _json({'condition': 'diabetes', 'verdict': 'limit', 'reason': 'ভাত'});
    }, calls.add);
    final verdict = await api.get('/x', language: 'bn', read: FoodVerdictDto.read);
    expect(asked.toString(), 'https://pathya.example/api/v1/x?lang=bn');
    expect((verdict.verdict, verdict.reason), (Verdict.limit, 'ভাত'));
    // the list of devices calls this phone by it
    expect(agent, startsWith('Pathya/0.1.0 ('));
    expect((calls.single.status, calls.single.requestId), (200, '5ec199c9-5cb1'));
  });

  test('a verdict this version does not know is unknown, a missing piece is named', () async {
    final newer = _api((_) async => _json({'condition': 'x', 'verdict': 'brand_new', 'reason': ''}));
    expect((await newer.get('/x', language: 'en', read: FoodVerdictDto.read)).verdict, Verdict.unknown);
    final broken = _api((_) async => _json({'condition': 'x', 'verdict': 'ok'}));
    await expectLater(broken.get('/x', language: 'en', read: FoodVerdictDto.read), throwsA(isA<ShapeError>().having((error) => error.at, 'at', '/x.reason')));
  });

  test('a refusal carries the server\'s words, code, fields and request id', () async {
    final api = _api(
      (_) async => _json({
        'error': 'না',
        'code': 'invalid',
        'fields': {'name': 'লিখুন'},
      }, 422),
    );
    await expectLater(
      api.get('/x', language: 'bn', read: (json, _) => json),
      throwsA(
        isA<ApiError>().having((error) => (error.status, error.message, error.code, error.requestId), 'said', (422, 'না', 'invalid', '5ec199c9-5cb1')).having(
          (error) => error.fields,
          'fields',
          {'name': 'লিখুন'},
        ),
      ),
    );
  });

  test('no answer at all is status 0', () async {
    final calls = <Call>[];
    final api = _api((_) async => throw http.ClientException('gone'), calls.add);
    await expectLater(api.get('/x', language: 'en', read: (json, _) => json), throwsA(isA<ApiError>().having((error) => error.isOffline, 'offline', true)));
    expect(calls.single.hasFailed, isTrue);
  });
}
