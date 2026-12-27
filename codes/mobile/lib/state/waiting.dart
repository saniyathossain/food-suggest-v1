import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The changes to the meal log on their way to the server, oldest first. They lie in the vault until the server has them, so neither a lost
/// connection nor a closed app loses a meal. One is sent after another; whoever signs out takes them along.
class WaitingKeeper extends AsyncNotifier<List<Waiting>> {
  static const _name = 'waiting';
  static const _pause = Duration(seconds: 30);

  bool _isSending = false;
  Timer? _again;

  @override
  Future<List<Waiting>> build() async {
    ref.onDispose(() => _again?.cancel());
    if (ref.watch(sessionProvider.select((session) => session?.token)) == null) return const [];
    ref.listen(connectionProvider, (_, isReached) {
      if (isReached) unawaited(send());
    });
    final kept = _read(await ref.watch(phoneProvider).vault.read(_name));
    if (kept.isNotEmpty) unawaited(Future(send));
    return kept;
  }

  static List<Waiting> _read(String? kept) {
    if (kept == null) return const [];
    try {
      return readList(jsonDecode(kept), _name, Waiting.read);
    } on ShapeError {
      return const [];
    } on FormatException {
      return const [];
    }
  }

  List<Waiting> get _changes => state.value ?? const [];

  void _keep(List<Waiting> changes) {
    final token = ref.read(sessionProvider)?.token;
    if (token == null) return;
    state = AsyncData(changes);
    unawaited(
      ref
          .read(phoneProvider)
          .vault
          .write(_name, jsonEncode([for (final change in changes) change.toJson()]), isWanted: () => ref.read(sessionProvider)?.token == token),
    );
  }

  void _put(Waiting change, Waiting? other) => _keep([
    for (final known in _changes)
      if (known.key != change.key) known else ?other,
  ]);

  Future<void> add(WaitingEntry meal) async {
    await future;
    if (!ref.mounted) return;
    _keep([..._changes, meal]);
    unawaited(send());
  }

  /// One that never left the phone is simply dropped; any other is removed on the server too.
  Future<void> remove(LoggedFood food, {required int person, required String day}) async {
    await future;
    if (!ref.mounted) return;
    if (food.entry case final int entry) {
      _keep([..._changes, WaitingRemoval(key: madeUpName(), person: person, day: day, name: food.name, entry: entry, isDish: food.isDish)]);
      return unawaited(send());
    }
    _keep([
      for (final change in _changes)
        if (change.key != food.key) change,
    ]);
  }

  /// Sends what waits. Safe to call at any time.
  Future<void> send() async {
    if (_isSending) return;
    _isSending = true;
    _again?.cancel();
    try {
      while (ref.mounted && _changes.isNotEmpty) {
        final next = _changes.where((change) => !change.isSent).firstOrNull;
        if (!await (next == null ? _settle() : _sendOne(next))) return;
      }
    } finally {
      _isSending = false;
    }
  }

  /// False when it has to wait longer.
  Future<bool> _sendOne(Waiting change) async {
    final api = ref.read(apiProvider);
    final language = ref.read(languageProvider).name;
    final path = '/me/profiles/${change.person}/meals';
    try {
      switch (change) {
        case WaitingMeal():
          final body = {'food': change.food, 'grams': change.grams, 'eaten_on': change.day, 'meal': change.meal.wire};
          final saved = await api.send('POST', path, language: language, read: SavedDto.read, body: body, isPersonal: true, once: change.key);
          if (ref.mounted) _onSaved(change, saved.id.toInt());
        case WaitingDish():
          final body = {...change.what.named, 'eaten': change.share, 'eaten_on': change.day, 'meal': change.meal.wire};
          final saved = await api.send('POST', '$path/dishes', language: language, read: SavedDto.read, body: body, isPersonal: true, once: change.key);
          if (ref.mounted) _onSaved(change, saved.id.toInt());
        case WaitingRemoval(:final isDish, :final entry):
          await api.send('DELETE', isDish ? '$path/dishes/$entry' : '$path/$entry', language: language, read: readNothing, isPersonal: true);
          if (ref.mounted) _put(change, change.sent());
      }
    } on ApiError catch (error) {
      if (!ref.mounted) return false;
      if (change is WaitingRemoval && error.status == 404) {
        _put(change, change.sent());
        return true;
      }
      return _onFailed(change, error);
    } on ShapeError {
      // the server has it, only its answer cannot be read by this version
      if (ref.mounted) _put(change, null);
    }
    return ref.mounted;
  }

  void _onSaved(WaitingEntry meal, int entry) {
    if (_changes.any((change) => change.key == meal.key)) return _put(meal, meal.sentAs(entry));
    // it was taken away again while it was on its way
    _keep([..._changes, WaitingRemoval(key: madeUpName(), person: meal.person, day: meal.day, name: meal.name, entry: entry, isDish: meal is WaitingDish)]);
  }

  bool _onFailed(Waiting change, ApiError error) {
    // without a connection the way back is told by connectionProvider; without a session there is nobody to send for
    if (error.isOffline || error.status == 401) return false;
    if (error.status >= 500 || error.status == 429 || error.status == 408) {
      _again = Timer(_pause, send);
      return false;
    }
    _put(change, null);
    final why = error.fields.values.firstOrNull ?? error.message;
    ref.read(refusedProvider.notifier).tell((name: change.name, why: why));
    return true;
  }

  /// Everything is sent: the days are read again, and only then do the changes leave the page, so nothing on it jumps.
  Future<bool> _settle() async {
    final sent = _changes;
    for (final asked in {for (final change in sent) (person: change.person, day: change.day)}) {
      try {
        await ref.read(shelfProvider).afresh(() => ref.refresh(dayLogProvider(asked).future));
      } on ApiError catch (error) {
        // it is on the server, but the page would lose it with the change; the way back from offline is told by connectionProvider
        if (ref.mounted && error.status >= 500) _again = Timer(_pause, send);
        if (error.isOffline || error.status >= 500) return false;
      } on ShapeError {
        // it is on the server; this version cannot read the day
      }
      if (!ref.mounted) return false;
    }
    if (!ref.read(connectionProvider)) return false;
    final gone = {for (final change in sent) change.key};
    _keep([
      for (final change in _changes)
        if (!gone.contains(change.key)) change,
    ]);
    for (final person in {for (final change in sent) change.person}) {
      ref.invalidate(weeksProvider(person));
    }
    return true;
  }
}

final waitingProvider = AsyncNotifierProvider<WaitingKeeper, List<Waiting>>(WaitingKeeper.new);

/// how many changes the server does not have
final unsentProvider = Provider<int>((ref) => (ref.watch(waitingProvider).value ?? const []).where((change) => !change.isSent).length);

/// The foods of one day of one person, with what waits.
final loggedFoodsProvider = Provider.autoDispose.family<List<LoggedFood>, LogDay>((ref, asked) {
  final changes = ref.watch(waitingProvider).value ?? const [];
  return foodsOf(ref.watch(dayLogProvider(asked)).shown, changes.where((change) => change.person == asked.person && change.day == asked.day));
});

typedef Refused = ({String name, String why});

/// The last change the server did not take, until the person has seen it.
class RefusedKeeper extends Notifier<Refused?> {
  @override
  Refused? build() {
    ref.watch(sessionProvider.select((session) => session?.token));
    return null;
  }

  void tell(Refused refused) => state = refused;

  void clear() => state = null;
}

final refusedProvider = NotifierProvider<RefusedKeeper, Refused?>(RefusedKeeper.new);
