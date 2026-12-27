import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/notices.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';

/// How often a few things happened, for the admin's page: a kind and a number, never who, where in the app, or about which food or illness. Nothing
/// leaves the phone unless the server says it counts, and nothing of it is written on the phone.
class Counter {
  Counter(this._ref);

  final Ref _ref;
  final Map<AppEventKind, int> _held = {};
  Timer? _next;
  bool _isSending = false;

  int get _sum => _held.values.fold(0, (sum, count) => sum + count);

  void note(AppEventKind kind) {
    // a sending that fails is not one more thing to send
    if (_isSending) return;
    final counting = _ref.read(settingsProvider).counting;
    if (_sum >= counting.keep) return;
    _held[kind] = (_held[kind] ?? 0) + 1;
    if (_sum >= counting.batch) {
      unawaited(send());
    } else {
      _next ??= Timer(counting.every, send);
    }
  }

  Future<void> send() async {
    _next?.cancel();
    _next = null;
    if (_isSending || _held.isEmpty) return;
    final given = Map.of(_held);
    _held.clear();
    if (!_ref.read(settingsProvider).counting.isOn) return;
    _isSending = true;
    try {
      final events = AppEventsDto(
        platform: Platform.isAndroid ? AppPlatform.android : AppPlatform.ios,
        version: _ref.read(buildProvider).version,
        events: [for (final MapEntry(key: name, value: count) in given.entries) AppEventDto(name: name, count: count)],
      );
      await _ref.read(apiProvider).send('POST', '/app/events', language: _ref.read(languageProvider).name, read: readNothing, body: events.toJson());
    } on ApiError catch (error) {
      if (!error.isOffline) return;
      // kept for the next time, up to what the app may hold
      given.forEach((kind, count) => _held[kind] = min((_held[kind] ?? 0) + count, _mostOfOne));
    } finally {
      _isSending = false;
    }
  }

  static const _mostOfOne = 1000;

  void stop() => _next?.cancel();
}

final counterProvider = Provider<Counter>((ref) {
  final counter = Counter(ref);
  ref.onDispose(counter.stop);
  return counter;
});

/// Works without anybody looking at it: counts the start, a phone whose protection is off and an update that was asked for, and takes the person
/// off a phone on which nothing personal may be kept.
final watchmanProvider = Provider<void>((ref) {
  final counter = ref.watch(counterProvider)..note(AppEventKind.opened);
  ref
    ..listen(isRootedProvider, fireImmediately: true, (was, rooted) {
      if ((rooted.value ?? false) && !(was?.value ?? false)) counter.note(AppEventKind.rooted);
    })
    ..listen(noticeProvider.select((notice) => notice?.kind == NoticeKind.newer), fireImmediately: true, (_, isAsked) {
      if (isAsked) counter.note(AppEventKind.updateShown);
    })
    ..listen(isTooOldProvider, fireImmediately: true, (_, isTooOld) {
      if (isTooOld) counter.note(AppEventKind.updateShown);
    })
    ..listen(isClosedProvider, fireImmediately: true, (_, isClosed) {
      if (isClosed) unawaited(Future(() => ref.mounted ? ref.read(sessionProvider.notifier).signOut() : null));
    });
});
