import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/infra/api.dart';

/// Against a real socket: what a waiting call does to the server is not seen through a stand-in.
void main() {
  late HttpServer server;
  setUp(() async => server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
  tearDown(() => server.close(force: true));

  Api open({Duration timeout = const Duration(milliseconds: 200), void Function(Call call)? onCall}) =>
      Api(server: 'http://127.0.0.1:${server.port}', version: '0.1.0', timeout: timeout, onCall: onCall);

  test('a call that waited too long is ended, not only given up', () async {
    // a bare socket: it hears at once that the other side hung up
    final bare = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(bare.close);
    final hungUp = Completer<void>();
    void end() => hungUp.isCompleted ? null : hungUp.complete();
    bare.listen((socket) {
      socket
        ..write('HTTP/1.1 200 OK\r\ncontent-length: 100\r\n\r\n{')
        ..listen((_) {}, onDone: end, onError: (_) => end());
    });
    final calls = <Call>[];
    final api = Api(server: 'http://127.0.0.1:${bare.port}', version: '0.1.0', timeout: const Duration(milliseconds: 200), onCall: calls.add);
    await expectLater(api.get('/x', language: 'en', read: readNothing), throwsA(isA<ApiError>()));
    expect(calls.single.failure, 'timeout');
    await hungUp.future.timeout(const Duration(seconds: 1));
  });

  test('an answer without an end is cut', () async {
    var sent = 0;
    server.listen((request) async {
      final piece = List.filled(1 << 20, 32);
      try {
        for (; sent < 64; sent += 1) {
          request.response.add(piece);
          await request.response.flush();
        }
        await request.response.close();
      } on Object {
        return;
      }
    });
    final calls = <Call>[];
    final api = open(timeout: const Duration(seconds: 10), onCall: calls.add);
    await expectLater(api.get('/x', language: 'en', read: readNothing), throwsA(isA<ApiError>()));
    expect(calls.single.failure, 'too long');
    expect(sent, lessThan(64));
  });

  test('a call nobody waits for any more is ended quietly', () async {
    server.listen((_) {});
    final (gone, calls, told) = (Completer<void>(), <Call>[], <bool>[]);
    final api = Api(
      server: 'http://127.0.0.1:${server.port}',
      version: '0.1.0',
      onCall: calls.add,
      caller: Caller(onAnswered: ({required isReached}) => told.add(isReached)),
    );
    final asked = api.get('/x', language: 'en', read: readNothing, until: gone.future);
    Timer(const Duration(milliseconds: 50), gone.complete);
    await expectLater(asked, throwsA(isA<ApiError>())).timeout(const Duration(seconds: 1));
    expect([...calls, ...told], isEmpty);
  });
}
