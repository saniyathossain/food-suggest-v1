import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/copies.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';

/// What came in while a page already stood there with its copy: the next build of the provider takes it from here.
class Shelf {
  final Map<String, Object> _ready = {};
  bool _wantsFresh = false;

  /// For a page that is pulled down: [refresh] waits for the server and does not stop at the copy.
  Future<Body> afresh<Body>(Future<Body> Function() refresh) {
    _wantsFresh = true;
    try {
      return refresh();
    } finally {
      _wantsFresh = false;
    }
  }
}

final shelfProvider = Provider<Shelf>((ref) {
  ref
    ..watch(serverProvider)
    ..watch(languageProvider);
  final shelf = Shelf();
  // what came for one person is not there for the next
  ref.listen(sessionProvider.select((session) => session?.token), (_, _) => shelf._ready.clear());
  return shelf;
});

/// GET [path] as the pages read it: the copy of last time at once, and the server beside it. When the server has something else, the provider
/// is built again with that. Without a connection the copy stays; without a copy the failure comes out. With [hasOneCopy] the next question takes
/// the place of the last one on the phone, whatever [query] says: for one that names the day. [slot] gives it that many places instead of one, and
/// [suits] says whether what lies there answers this very question. With [isTelling] the answer is everybody's, but that it was opened says something
/// about a person: it is asked for without a name and its copy lies in the vault.
FutureOr<Body> kept<Body extends Object>(
  Ref ref,
  String path, {
  required Reader<Body> read,
  Map<String, String> query = const {},
  bool isPersonal = false,
  bool isTelling = false,
  bool hasOneCopy = false,
  String slot = '',
  bool Function(Body body)? suits,
}) {
  final asked = _Asked(
    path: path,
    query: query,
    read: read,
    isPersonal: isPersonal,
    isTelling: isTelling,
    hasOneCopy: hasOneCopy,
    slot: slot,
    suits: suits,
    language: ref.watch(languageProvider).name,
    api: ref.watch(apiProvider),
    copies: ref.watch(phoneProvider).copies,
    shelf: ref.watch(shelfProvider),
    token: isPersonal || isTelling ? ref.watch(sessionProvider.select((session) => session?.token)) : null,
    container: ref.container,
  );
  // what was read without a connection, or could not be read, is asked for again when the server is back
  ref.listen(connectionProvider, (was, isReached) {
    if (isReached && was == false) unawaited(asked.check(ref));
  });
  if (asked.shelf._ready.remove(asked.name) case final Body body when suits?.call(body) ?? true) return body;
  return asked.answer(ref, wantsFresh: asked.shelf._wantsFresh);
}

String _nameOf(String language, List<String> parts, Map<String, String> query) =>
    [language, ...parts, for (final part in query.entries) '${part.key}=${part.value}'].join(' ');

/// The copies of a personal answer leave the phone, in every language: for something that was deleted.
Future<void> forget(Ref ref, String path, {Map<String, String> query = const {}}) async {
  final copies = ref.read(phoneProvider).copies;
  for (final language in Language.values) {
    await copies.drop(_nameOf(language.name, [path], query), isPersonal: true);
  }
}

class _Asked<Body extends Object> {
  _Asked({
    required this.path,
    required this.query,
    required this.read,
    required this.isPersonal,
    required this.isTelling,
    required this.hasOneCopy,
    required this.slot,
    required this.suits,
    required this.language,
    required this.api,
    required this.copies,
    required this.shelf,
    required this.token,
    required this._container,
  });

  final String path;
  final Map<String, String> query;
  final Reader<Body> read;
  final bool isPersonal;
  final bool isTelling;
  final bool hasOneCopy;
  final String slot;
  final bool Function(Body body)? suits;
  final String language;
  final Api api;
  final Copies copies;
  final Shelf shelf;

  /// whose copy it is; null for a visitor, and for what is nobody's
  final String? token;
  final ProviderContainer _container;

  /// the copy, or what came last
  Copy? _seen;

  late final String name = _nameOf(language, [if (!isPersonal) api.server, path, if (slot.isNotEmpty) slot], hasOneCopy ? const {} : query);

  bool get _liesInVault => isPersonal || isTelling;

  /// Personal, and nobody is signed in: there is nothing to ask, to show or to keep.
  bool get _isNobodys => isPersonal && token == null;

  Future<Body> answer(Ref ref, {required bool wantsFresh}) async {
    if (_isNobodys) throw const ApiError(401, '', code: 'unauthorized');
    final copy = await copies.read(name, isPersonal: _liesInVault);
    final seen = copy == null ? null : await _bodyOf(copy);
    if (seen != null) _seen = copy;
    if (seen != null && !wantsFresh) {
      unawaited(check(ref));
      return seen;
    }
    try {
      return await _ask(ref) ?? seen!;
    } on ApiError catch (error) {
      if (seen != null && (error.isOffline || error.status >= 500)) return seen;
      rethrow;
    }
  }

  /// null for a copy that answers another question, or that an older version of the app wrote in another shape
  Future<Body?> _bodyOf(Copy copy) async {
    try {
      final body = await readBody(copy.bytes, read, path);
      return suits?.call(body) ?? true ? body : null;
    } on ShapeError {
      return null;
    }
  }

  /// Null when the server still has what the phone has.
  Future<Body?> _ask(Ref ref) async {
    final came = await api.ask(path, language: language, read: read, query: query, isPersonal: isPersonal, mark: _seen?.mark ?? '');
    if (came == null || listEquals(came.bytes, _seen?.bytes)) return null;
    final copy = _seen = Copy(bytes: came.bytes, mark: came.mark);
    unawaited(copies.write(name, copy, isPersonal: _liesInVault, isWanted: () => _container.read(sessionProvider)?.token == token));
    return came.body;
  }

  Future<void> check(Ref ref) async {
    if (_isNobodys) return;
    try {
      final body = await _ask(ref);
      if (body == null || !ref.mounted) return;
      shelf._ready[name] = body;
      ref.invalidateSelf();
    } on ApiError catch (error) {
      // gone from the server: the copy goes too, and the page says so
      if (error.status != 404) return;
      await copies.drop(name, isPersonal: _liesInVault);
      if (ref.mounted) ref.invalidateSelf();
    } on ShapeError {
      return; // this version of the app cannot read the new answer; the old one still stands
    }
  }
}

/// What a page shows of an answer: what is known, also while it is asked for again, but never the words of another language or of the person who was
/// signed in before. A failure still carries those along; what may stay in spite of one, [kept] has already given as the answer.
extension Shown<Body> on AsyncValue<Body> {
  Body? get shown => isReloading || hasError ? null : value;
}
