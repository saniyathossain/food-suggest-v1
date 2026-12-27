import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The dishes somebody puts together. A visitor's stay on this phone. Somebody signed in has them in the account: a change is kept here first and
/// goes there when the hand rests, so nothing is lost without a connection. What belongs to an account lies in the vault and goes at sign-out.
class DishKeeper extends Notifier<DishShelf> {
  static const _name = 'dishes';
  static const _handRests = Duration(milliseconds: 900);
  static const _pause = Duration(seconds: 30);

  Timer? _next;
  bool _isSending = false;

  /// what waits in the vault is on the shelf; nothing is written over it before
  bool _isWhole = false;

  int? get _account => ref.read(_accountProvider);

  static Dish _blank(int? account) => Dish(id: madeUpName(), account: account);

  @override
  DishShelf build() {
    ref.onDispose(() => _next?.cancel());
    _isWhole = false;
    final account = ref.watch(_accountProvider);
    final here = _read(ref.watch(phoneProvider).notes[_name]) ?? DishShelf(open: _blank(account));
    if (account != null) {
      ref.listen(connectionProvider, (_, isReached) {
        if (isReached) unawaited(send());
      });
      unawaited(Future(() => _unpack(account)));
    }
    return here.open.isBlank ? here.having(open: _blank(account)) : here;
  }

  static DishShelf? _read(String? kept) {
    if (kept == null) return null;
    try {
      return DishShelf.read(jsonDecode(kept), _name);
    } on ShapeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<void> _unpack(int account) async {
    if (!ref.mounted) return;
    final mine = _read(await ref.read(phoneProvider).vault.read(_name));
    if (!ref.mounted || _account != account) return;
    _isWhole = true;
    if (mine == null) return;
    final known = {for (final dish in state.filled) dish.id};
    final others = [
      for (final dish in mine.others)
        if (!known.contains(dish.id)) dish,
    ];
    final whole = state.having(others: [...state.others, ...others], gone: {...state.gone, ...mine.gone});
    state = mine.open.isBlank || known.contains(mine.open.id)
        ? whole
        : whole.open.isBlank
        ? whole.having(open: mine.open)
        : whole.having(others: [mine.open, ...whole.others]);
    if (state.unsent > 0) unawaited(send());
  }

  void _keep(DishShelf shelf) {
    state = shelf;
    ref.read(phoneProvider).notes[_name] = jsonEncode(shelf.partOf(null));
    if (_account == null) return;
    _next?.cancel();
    _next = Timer(_handRests, send);
  }

  Future<void> _pack(int account) async {
    if (!_isWhole) return;
    await ref.read(phoneProvider).vault.write(_name, jsonEncode(state.partOf(account)), isWanted: () => ref.mounted && _account == account);
  }

  void change(Dish Function(Dish open) change) {
    // one that was made on this phone before stays here until it is taken along; a new one is the account's
    final open = state.open.isBlank ? state.open.owned(_account) : state.open;
    final next = change(open);
    _keep(state.having(open: next.isSent && !next.reads(open) ? next.owned(next.account) : next));
  }

  void open(Dish dish) => _keep(state.opened(dish));

  /// A dish made elsewhere goes on the shelf and is the open one.
  void add(Dish Function(String id) made) => _keep(state.opened(made(madeUpName()).owned(_account)));

  void startNew() => _keep(state.opened(_blank(_account)));

  /// Takes the open one away, from the account too; the last one before it opens, or else [then].
  void remove({Dish? then}) {
    final DishShelf(:open, :others, :gone) = state;
    _keep(
      DishShelf(
        open: others.firstOrNull ?? then ?? _blank(_account),
        others: others.skip(1).toList(),
        gone: {...gone, if (open.account != null && !open.isBlank) open.id},
      ),
    );
  }

  /// The dishes of this phone go to the account, as many as it has [room] for.
  void takeAlong(int room) {
    final going = state.filled.where((dish) => dish.account == null).take(room).map((dish) => dish.id).toSet();
    _keep(going.fold(state, (shelf, id) => shelf.changing(id, (dish) => dish.owned(_account))));
    unawaited(send());
  }

  /// The account was read: an open dish that was changed or deleted on another device follows it.
  void follow(KeptDishesDto kept) {
    final (account, open) = (_account, state.open);
    if (account == null || _isSending || !open.isSent) return;
    final there = kept.dishes.where((dish) => dish.key == open.id).firstOrNull;
    final now = there == null ? _blank(account) : Dish.kept(there, account);
    if (!now.reads(open)) state = state.having(open: now);
  }

  /// Puts what is new in the vault and sends what waits. Safe to call at any time.
  Future<void> send() async {
    _next?.cancel();
    final account = _account;
    if (account == null) return;
    unawaited(_pack(account));
    if (_isSending) return;
    _isSending = true;
    try {
      while (ref.mounted && _account == account && state.unsent > 0) {
        final gone = state.gone.firstOrNull;
        if (!await (gone == null ? _bring(state.filled.firstWhere((dish) => dish.isUnsent)) : _takeAway(gone))) return;
        if (ref.mounted) unawaited(_pack(account));
        // the hand is at it again: the next rest sends it
        if (_next?.isActive ?? false) return;
      }
    } finally {
      _isSending = false;
    }
  }

  /// False when it has to wait longer.
  Future<bool> _bring(Dish dish) async {
    switch (await _tell('PUT', dish.id, body: dish.whole)) {
      case _Told.later:
        return false;
      case _Told.refused:
        // the plan is full: it stays on this phone, and its place says so
        _set(state.changing(dish.id, (dish) => dish.owned(null)));
      case _Told.done:
        if (!await _readAgain()) return false;
        _set(state.arrived(dish));
    }
    return true;
  }

  Future<bool> _takeAway(String id) async {
    // one that the account does not know is gone too
    if (await _tell('DELETE', id) == _Told.later || !await _readAgain()) return false;
    _set(state.having(gone: {...state.gone}..remove(id)));
    return true;
  }

  void _set(DishShelf shelf) {
    state = shelf;
    ref.read(phoneProvider).notes[_name] = jsonEncode(shelf.partOf(null));
  }

  Future<_Told> _tell(String method, String id, {Map<String, Object?>? body}) async {
    try {
      final path = '/me/dishes/${Uri.encodeComponent(id)}';
      await ref.read(apiProvider).send(method, path, language: ref.read(languageProvider).name, read: readNothing, body: body, isPersonal: true);
    } on ApiError catch (error) {
      if (!ref.mounted || _waits(error)) return _Told.later;
      return _Told.refused;
    }
    return ref.mounted ? _Told.done : _Told.later;
  }

  /// The account's list with the change in it, so that nothing on the page jumps when this phone lets go of the dish.
  Future<bool> _readAgain() async {
    try {
      await ref.read(shelfProvider).afresh(() => ref.refresh(myDishesProvider.future));
    } on ApiError catch (error) {
      return ref.mounted && !_waits(error);
    } on ShapeError {
      // the server has it; this version cannot read the list
    }
    return ref.mounted;
  }

  /// Without a connection the way back is told by connectionProvider; a server in trouble is asked again after a while.
  bool _waits(ApiError error) {
    if (error.isOffline || error.status == 401) return true;
    if (error.status < 500 && error.status != 429 && error.status != 408) return false;
    if (ref.mounted) _next = Timer(_pause, send);
    return true;
  }
}

enum _Told { done, refused, later }

final _accountProvider = Provider<int?>((ref) => ref.watch(sessionProvider.select((session) => session?.me.id.toInt())));

final dishesProvider = NotifierProvider<DishKeeper, DishShelf>(DishKeeper.new);

/// The dishes in the account, the last changed first.
final myDishesProvider = FutureProvider.autoDispose<KeptDishesDto>((ref) {
  stayWhileSignedIn(ref);
  return kept(ref, '/me/dishes', read: KeptDishesDto.read, isPersonal: true);
}, retry: (count, error) => null);

/// The dishes as the maker shows them: this phone's and the account's. [hereOnly] of them are on this phone only, and [room] more fit in the account.
typedef Kitchen = ({List<Dish> filled, bool isSignedIn, int hereOnly, int? most, int room});

final kitchenProvider = Provider.autoDispose<Kitchen>((ref) {
  final shelf = ref.watch(dishesProvider);
  final account = ref.watch(_accountProvider);
  if (account == null) return (filled: shelf.filled, isSignedIn: false, hereOnly: 0, most: null, room: 0);
  ref.listen(myDishesProvider, (_, next) {
    if (next.shown case final KeptDishesDto kept) ref.read(dishesProvider.notifier).follow(kept);
  });
  final kept = ref.watch(myDishesProvider).shown;
  final here = {for (final dish in shelf.filled) dish.id, ...shelf.gone};
  final there = {for (final dish in kept?.dishes ?? const <KeptDishDto>[]) dish.key};
  final taken = there.length + shelf.filled.where((dish) => dish.isUnsent && !there.contains(dish.id)).length;
  final most = kept?.most?.toInt();
  return (
    filled: [
      ...shelf.filled,
      for (final dish in kept?.dishes ?? const <KeptDishDto>[])
        if (!here.contains(dish.key)) Dish.kept(dish, account),
    ],
    isSignedIn: true,
    // not known before the account was read
    hereOnly: kept == null ? 0 : shelf.filled.where((dish) => dish.account == null).length,
    most: most,
    room: kept == null ? 0 : ((most ?? mostDishes) - taken).clamp(0, mostDishes),
  );
});

const _rest = Duration(milliseconds: 220);

/// What the open dish comes to, counted by the server when the finger rests. The last figures of the same dish stay on show meanwhile.
final dishFiguresProvider = FutureProvider.autoDispose.family<DishFiguresDto?, String>((ref, id) async {
  final asked = ref.watch(dishesProvider.select((shelf) => shelf.open.id == id && shelf.open.parts.isNotEmpty ? jsonEncode(shelf.open.ask) : null));
  if (asked == null) return null;
  final language = ref.watch(languageProvider);
  final api = ref.watch(apiProvider);
  await Future<void>.delayed(_rest);
  // overtaken by a newer question: nobody waits for this one
  if (!ref.mounted) return null;
  final figures = await api.send(
    'POST',
    '/recipes/figures',
    language: language.name,
    body: jsonDecode(asked) as Map<String, Object?>,
    read: DishFiguresDto.read,
  );
  if (ref.mounted) ref.read(counterProvider).noteOnce(AppEventKind.dishCounted, id);
  return figures;
}, retry: (count, error) => null);
