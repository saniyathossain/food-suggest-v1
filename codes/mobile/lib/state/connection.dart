import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/state/server.dart';

/// Whether the last call reached the server. While it did not, the app asks again now and then, so the pages come alive by themselves.
class Connection extends Notifier<bool> {
  static const _pauses = [Duration(seconds: 5), Duration(seconds: 10), Duration(seconds: 20), Duration(seconds: 40)];

  Timer? _next;
  int _tries = 0;
  bool _isResting = false;

  @override
  bool build() {
    ref.onDispose(() => _next?.cancel());
    return true;
  }

  void note({required bool isReached}) {
    if (isReached != state) state = isReached;
    if (isReached) {
      _next?.cancel();
      _next = null;
      _tries = 0;
    } else if (_next == null && !_isResting) {
      _next = Timer(_pauses[_tries.clamp(0, _pauses.length - 1)], _knock);
      _tries += 1;
    }
  }

  /// The app is in the background: it asks nothing there.
  void rest() {
    _isResting = true;
    _next?.cancel();
    _next = null;
  }

  /// Somebody looks at it again: they need not wait for the next turn.
  void wake() {
    _isResting = false;
    _tries = 0;
    if (!state) unawaited(_knock());
  }

  Future<void> _knock() async {
    _next = null;
    try {
      await ref.read(apiProvider).get('/app/config', language: 'en', read: readNothing);
    } on ApiError {
      return; // the api has already told
    }
  }
}

final connectionProvider = NotifierProvider<Connection, bool>(Connection.new);
