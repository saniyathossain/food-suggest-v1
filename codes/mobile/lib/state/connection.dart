import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/outage.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/network.dart';
import 'package:pathya/state/server.dart';

/// Whether the last call reached the server. While it did not, the app asks again now and then, so the pages come alive by themselves.
class Connection extends Notifier<bool> {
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
      ref.read(outageProvider.notifier)._end();
    } else if (_next == null && !_isResting) {
      final pause = pauseAfter(_tries);
      _next = Timer(pause, _knock);
      _tries += 1;
      ref.read(outageProvider.notifier)._wait(pause);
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

  /// Somebody does not want to wait for the next turn.
  void askNow() {
    if (state || (ref.read(outageProvider)?.isAsking ?? false)) return;
    unawaited(_knock());
  }

  Future<void> _knock() async {
    _next?.cancel();
    _next = null;
    ref.read(outageProvider.notifier)._ask();
    try {
      await ref.read(apiProvider).get('/app/config', language: 'en', read: readNothing);
    } on ApiError {
      return; // the api has already told
    }
  }
}

final connectionProvider = NotifierProvider<Connection, bool>(Connection.new);

/// How to learn whether the phone has a network; tests bring their own.
final networkProvider = Provider<Future<bool> Function()>((_) => hasNetwork);

/// What there is to say while the server does not answer; null while it does.
class OutageKeeper extends Notifier<Outage?> {
  @override
  Outage? build() => null;

  void _wait(Duration pause) {
    final now = DateTime.now();
    final until = now.add(pause);
    state = state?.copyWith(until: until, pause: pause, isAsking: false) ?? Outage(since: now, until: until, pause: pause);
    unawaited(_look());
  }

  void _ask() {
    if (state case final Outage outage) state = outage.copyWith(isAsking: true, tries: outage.tries + 1);
  }

  void _end() => state = null;

  Future<void> _look() async {
    final hasOne = await ref.read(networkProvider)();
    if (ref.mounted && state?.hasNetwork != hasOne) state = state?.copyWith(hasNetwork: hasOne);
  }
}

final outageProvider = NotifierProvider<OutageKeeper, Outage?>(OutageKeeper.new);
