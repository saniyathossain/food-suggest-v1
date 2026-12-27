import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pathya/domain/masking.dart';
import 'package:pathya/infra/api.dart';

/// The last calls, in memory only: gone when the app closes.
class CallStore extends ChangeNotifier {
  static const _most = 100;
  final Queue<Call> _calls = Queue();

  Iterable<Call> get calls => _calls;

  /// the last call failed: the button turns red
  bool get isInTrouble => _calls.isNotEmpty && _calls.first.hasFailed;

  void add(Call call) {
    if (_calls.length == _most) _calls.removeLast();
    _calls.addFirst(call);
    notifyListeners();
  }

  void clear() {
    _calls.clear();
    notifyListeners();
  }
}

const _longest = 20000;

/// The answer as it may be shown or copied: laid out, masked, and cut when it is very long.
String shownAnswer(Call call, {required bool showsHealth}) {
  if (call.answer.isEmpty) return '';
  final text = utf8.decode(call.answer, allowMalformed: true);
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    // not JSON, so nothing in it can be masked by name: say only what came
    return 'not JSON, ${call.answer.length} bytes';
  }
  final full = const JsonEncoder.withIndent('  ').convert(masked(json, showsHealth: showsHealth));
  return full.length > _longest ? '${full.substring(0, _longest)}\n… cut, ${full.length} characters in all' : full;
}

/// What was sent, laid out and masked. Passwords and tokens stay hidden whatever is asked.
String shownBody(Call call, {required bool showsHealth}) =>
    call.body == null ? '' : const JsonEncoder.withIndent('  ').convert(masked(call.body, showsHealth: showsHealth));

Map<String, String> shownHeaders(Map<String, String> headers) => {for (final header in headers.entries) header.key: isSecret(header.key) ? mask : header.value};

/// The call as a command for a terminal. A session never goes in: `$PATHYA_TOKEN` stands in its place.
String curlOf(Call call) {
  String quoted(String text) => "'${text.replaceAll("'", r"'\''")}'";
  return [
    'curl -i -X ${call.method} ${quoted('${call.address}')}',
    for (final header in call.sent.entries)
      if (header.key.toLowerCase() == 'authorization')
        '-H "${header.key}: Bearer \$PATHYA_TOKEN"'
      else
        '-H ${quoted('${header.key}: ${shownHeaders({header.key: header.value})[header.key]}')}',
    if (call.body != null) '--data ${quoted(jsonEncode(masked(call.body)))}',
  ].join(' \\\n  ');
}
