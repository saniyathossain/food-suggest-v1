import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:pathya/config/trap.dart';
import 'package:pathya/infra/call.dart';
import 'package:pathya/shared/headers.dart';
import 'package:pathya/shared/reading.dart';

export 'package:pathya/infra/call.dart';

/// What the app is to the server, asked anew for every call: who is signed in may have changed since the last one.
class Caller {
  const Caller({this.device = '', this.token, this.onRefused, this.onAnswered, this.onFault});

  /// made by the app when it was installed
  final String device;

  /// the session, or null for somebody who has not signed in
  final String? Function()? token;

  /// the server no longer knows the session [token] was sent for
  final void Function(String token)? onRefused;

  /// after every call: whether the server could be reached
  final void Function({required bool isReached})? onAnswered;

  /// a call went wrong that did reach out: too slow, too long, broken on the server, or in a shape the app cannot read
  final void Function()? onFault;
}

final _phoneKind = switch (Platform.operatingSystem) {
  'ios' => 'iPhone',
  'android' => 'Android',
  _ => 'other',
};

/// The only door to the server.
class Api {
  Api({required this.server, required this.version, http.Client? client, this.onCall, this.caller = const Caller(), this.timeout = const Duration(seconds: 15)})
    : _client = client ?? http.Client();

  final String server;
  final String version;
  final Caller caller;
  final void Function(Call call)? onCall;
  final http.Client _client;

  /// the settings from the server may change it while the app runs
  Duration timeout;

  void close() => _client.close();

  /// GET /api/v1[path], read with [read]: a function of a class or a file, for it may run on another thread. Every failure comes out as an
  /// [ApiError] or a ShapeError. Null when the answer is still the one marked [mark].
  Future<Answer<Body>?> ask<Body>(
    String path, {
    required String language,
    required Reader<Body> read,
    Map<String, String> query = const {},
    bool isPersonal = false,
    String mark = '',
    Future<void>? until,
  }) async {
    final (call, answer) = await _send(
      'GET',
      path,
      language,
      query,
      isPersonal: isPersonal,
      until: until,
      more: {if (mark.isNotEmpty) Headers.ifNotMark: mark},
    );
    if (answer.statusCode == 304) {
      onCall?.call(call);
      return null;
    }
    return _read(call, answer, read);
  }

  /// [until] is when nobody waits for the answer any more: the call is ended then.
  Future<Body> get<Body>(
    String path, {
    required String language,
    required Reader<Body> read,
    Map<String, String> query = const {},
    bool isPersonal = false,
    Future<void>? until,
  }) async => (await ask(path, language: language, read: read, query: query, isPersonal: isPersonal, until: until))!.body;

  /// POST, PUT or DELETE. With [saysDevice] the server also learns which phone this is: only signing in needs it. [token] speaks for a session
  /// that is no longer the one of the app. With a name in [once] the server makes this change one time, however often it is sent.
  Future<Body> send<Body>(
    String method,
    String path, {
    required String language,
    required Reader<Body> read,
    Map<String, Object?>? body,
    bool isPersonal = false,
    bool saysDevice = false,
    String? token,
    String once = '',
  }) async {
    final (call, answer) = await _send(
      method,
      path,
      language,
      const {},
      isPersonal: isPersonal,
      token: token,
      body: body,
      more: {if (saysDevice) Headers.device: caller.device, if (once.isNotEmpty) Headers.once: once},
    );
    return (await _read(call, answer, read)).body;
  }

  Future<(Call, http.Response)> _send(
    String method,
    String path,
    String language,
    Map<String, String> query, {
    required bool isPersonal,
    required Map<String, String> more,
    Map<String, Object?>? body,
    String? token,
    Future<void>? until,
  }) async {
    if (trapPaths.contains(path)) throw StateError('nothing here calls $path');
    final address = Uri.parse('$server/api/v1$path').replace(queryParameters: {'lang': language, ...query});
    // a session goes only where it is needed, so public reads say nothing of who asks
    final session = token ?? (isPersonal ? caller.token?.call() : null);
    final headers = {
      Headers.language: language,
      Headers.client: 'app',
      Headers.version: version,
      // the list of devices calls this phone by it
      Headers.agent: 'Pathya/$version ($_phoneKind)',
      if (body != null) Headers.content: 'application/json',
      if (session != null) Headers.session: 'Bearer $session',
      ...more,
    };
    final asked = Call(at: DateTime.now(), method: method, address: address, path: path, sent: headers, body: body);
    final http.Response answer;
    final over = Completer<void>();
    try {
      final request = http.AbortableRequest(method, address, abortTrigger: over.future)
        ..headers.addAll(headers)
        ..followRedirects = false;
      if (body != null) request.bodyBytes = utf8.encode(jsonEncode(body));
      final coming = _client.send(request).then(_whole);
      answer = await (until == null ? coming : Future.any([coming, until.then((_) => throw const _Unwanted())])).timeout(timeout);
    } on _Unwanted {
      throw const ApiError(0, '');
    } on Exception catch (error) {
      onCall?.call(
        asked.failed(switch (error) {
          TimeoutException() => 'timeout',
          _TooLong() => 'too long',
          _ => 'unreachable',
        }),
      );
      if (error is TimeoutException || error is _TooLong) caller.onFault?.call();
      caller.onAnswered?.call(isReached: false);
      throw const ApiError(0, '');
    } finally {
      // whatever still runs of it ends here: giving up alone would leave the connection open
      over.complete();
    }
    caller.onAnswered?.call(isReached: true);
    final call = asked.answered(answer.statusCode, answer.headers, answer.bodyBytes);
    if (answer.statusCode < 400) return (call, answer);
    onCall?.call(call);
    if (answer.statusCode >= 500) caller.onFault?.call();
    if (answer.statusCode == 401 && session != null) caller.onRefused?.call(session);
    throw _refusal(answer.statusCode, _decoded(answer.bodyBytes), answer.headers[Headers.request] ?? '');
  }

  static Future<http.Response> _whole(http.StreamedResponse coming) async {
    final bytes = BytesBuilder(copy: false);
    await for (final piece in coming.stream) {
      bytes.add(piece);
      if (bytes.length > _most) throw const _TooLong();
    }
    return http.Response.bytes(bytes.takeBytes(), coming.statusCode, headers: coming.headers);
  }

  Future<Answer<Body>> _read<Body>(Call call, http.Response answer, Reader<Body> read) async {
    try {
      final body = await readBody(answer.bodyBytes, read, call.path);
      onCall?.call(call);
      return Answer(body: body, bytes: answer.bodyBytes, mark: answer.headers[Headers.mark] ?? '');
    } on ShapeError catch (error) {
      onCall?.call(call.failed('$error'));
      caller.onFault?.call();
      rethrow;
    }
  }

  static ApiError _refusal(int status, Object? json, String requestId) {
    final said = json is Map<String, Object?> ? json : const <String, Object?>{};
    final fields = said['fields'];
    return ApiError(
      status,
      said['error'] is String ? said['error']! as String : '',
      code: said['code'] is String ? said['code']! as String : '',
      fields: {
        if (fields is Map<String, Object?>)
          for (final field in fields.entries)
            if (field.value case final String why) field.key: why,
      },
      requestId: requestId,
    );
  }
}

/// many times the longest answer of the server
const _most = 8 << 20;

class _TooLong implements Exception {
  const _TooLong();
}

class _Unwanted implements Exception {
  const _Unwanted();
}

typedef Reader<Body> = Body Function(Object? json, String at);

/// A body and the bytes it was read from, which may be kept on the phone.
class Answer<Body> {
  const Answer({required this.body, required this.bytes, required this.mark});

  final Body body;
  final Uint8List bytes;

  /// what the server calls this very answer, to ask later whether it changed
  final String mark;
}

/// for an answer nobody reads
void readNothing(Object? json, String at) {}

/// A long answer is read beside the screen's own thread, so a moving page does not stop for it.
Future<Body> readBody<Body>(Uint8List bytes, Reader<Body> read, String at) async {
  if (bytes.length < _long) return read(_decoded(bytes), at);
  return Isolate.run(() => read(_decoded(bytes), at));
}

const _long = 48 * 1024;

Object? _decoded(List<int> bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return null;
  }
}
