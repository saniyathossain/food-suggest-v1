import 'package:pathya/shared/headers.dart';

export 'package:http/http.dart' show Client;

/// Why a call failed, in the shape of the API's own answer: `{error, code, fields}`.
class ApiError implements Exception {
  const ApiError(this.status, this.message, {this.code = '', this.fields = const {}, this.requestId = ''});

  /// 0 when no answer came
  final int status;

  /// in the reader's language, or empty when the server said nothing
  final String message;
  final String code;
  final Map<String, String> fields;
  final String requestId;

  bool get isOffline => status == 0;

  @override
  String toString() => 'ApiError $status $code $requestId';
}

/// One call from end to end, as the debug tools show it. Nothing in it is masked yet: that happens before it is shown or copied.
class Call {
  const Call({
    required this.at,
    required this.method,
    required this.address,
    required this.path,
    required this.sent,
    this.body,
    this.took = Duration.zero,
    this.status = 0,
    this.got = const {},
    this.answer = const [],
    this.failure = '',
  });

  final DateTime at;
  final String method;
  final Uri address;

  /// without the server and /api/v1
  final String path;
  final Map<String, String> sent;

  /// what was sent with it, or null
  final Map<String, Object?>? body;
  final Duration took;

  /// 0 when no answer came
  final int status;
  final Map<String, String> got;
  final List<int> answer;

  /// "timeout", "unreachable", or the piece of the answer this version of the app cannot read
  final String failure;

  String get requestId => got[Headers.request] ?? '';

  bool get hasFailed => failure.isNotEmpty || status >= 400;

  Call answered(int status, Map<String, String> got, List<int> answer) => _with(status: status, got: got, answer: answer, took: DateTime.now().difference(at));

  Call failed(String why) => _with(status: status, got: got, answer: answer, took: status == 0 ? DateTime.now().difference(at) : took, failure: why);

  Call _with({required int status, required Map<String, String> got, required List<int> answer, required Duration took, String failure = ''}) => Call(
    at: at,
    method: method,
    address: address,
    path: path,
    sent: sent,
    body: body,
    took: took,
    status: status,
    got: got,
    answer: answer,
    failure: failure,
  );
}
