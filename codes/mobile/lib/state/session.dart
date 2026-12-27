import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';

/// Somebody signed in on this phone.
class Session {
  const Session({required this.token, required this.expiresAt, required this.server, required this.me});

  /// Null when it is not a session, has run out, or was given by another server: a token never goes to a server that did not make it.
  static Session? of(String? kept, {required String server, required DateTime now}) {
    if (kept == null) return null;
    try {
      final map = readObject(jsonDecode(kept), 'session');
      final (token, expiresAt) = (readText(map['token'], 'token'), readWhole(map['expires_at'], 'expires_at'));
      if (readText(map['server'], 'server') != server || expiresAt * 1000 <= now.millisecondsSinceEpoch) return null;
      return Session(token: token, expiresAt: expiresAt, server: server, me: MeDto.read(map['me'], 'me'));
    } on ShapeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  final String token;

  /// unix seconds
  final int expiresAt;
  final String server;
  final MeDto me;

  String get kept => jsonEncode({'token': token, 'expires_at': expiresAt, 'server': server, 'me': me.toJson()});

  /// What is left to end this session on the server later: nothing that says whose it was.
  String get leaving => jsonEncode({'token': token, 'server': server});

  static String? tokenOfLeaving(String? kept, {required String server}) {
    if (kept == null) return null;
    try {
      final map = readObject(jsonDecode(kept), 'leaving');
      return readText(map['server'], 'server') == server ? readText(map['token'], 'token') : null;
    } on ShapeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// whether the person's tier holds it
  bool has(FeatureKey feature) => _held(feature) != 0;

  /// how many of it the tier holds, or null for as many as they like
  int? most(FeatureKey feature) => _held(feature) < 0 ? null : _held(feature);

  int _held(FeatureKey feature) => me.tier.features.where((held) => held.feature == feature).firstOrNull?.value.toInt() ?? 0;

  Session as(MeDto me) => Session(token: token, expiresAt: expiresAt, server: server, me: me);
}

/// Signing in and out. The session and all that belongs to the person lie in the phone's vault, and leave it together.
class SessionKeeper extends Notifier<Session?> {
  Phone get _phone => ref.read(phoneProvider);

  @override
  Session? build() {
    final server = ref.watch(serverProvider);
    final phone = ref.watch(phoneProvider);
    final kept = phone.takeSession();
    final session = Session.of(kept, server: server, now: DateTime.now());
    // run out, or the debug build has moved to another server
    if (session == null && (kept != null || !ref.isFirstBuild)) unawaited(phone.forgetPerson());
    unawaited(Future(() => _afterStart(session)));
    return session;
  }

  /// Ends what could not be ended last time, and reads who this is now: a tier may have changed since.
  Future<void> _afterStart(Session? session) async {
    if (!ref.mounted) return;
    final leaving = Session.tokenOfLeaving(_phone.takeLeaving(), server: ref.read(serverProvider));
    if (leaving != null) await _end(leaving);
    if (session != null) await refresh();
  }

  Future<void> refresh() async {
    try {
      final me = await ref.read(apiProvider).get('/auth/me', language: ref.read(languageProvider).name, read: _readMe, isPersonal: true);
      final now = state;
      if (!ref.mounted || now == null) return;
      // the server answers "nobody" for a session it no longer knows
      if (me == null) return onRefused(now.token);
      _keep(now.as(me));
    } on Exception {
      return; // who it was stays; every page says for itself when the server is away
    }
  }

  Future<void> signIn({required String email, required String password}) => _open('/auth/token', {'email': email, 'password': password, 'seal': ?_phone.seal});

  Future<void> register({required String name, required String email, required String password}) async {
    await _open('/auth/token/register', {'name': name, 'email': email, 'password': password, 'locale': ref.read(languageProvider).name});
    if (ref.mounted) ref.read(counterProvider).note(AppEventKind.signedUp);
  }

  Future<void> _open(String path, Map<String, Object?> body) async {
    final server = ref.read(serverProvider);
    final given = await ref
        .read(apiProvider)
        .send('POST', path, language: ref.read(languageProvider).name, read: AppSessionDto.read, saysDevice: true, body: body);
    if (!ref.mounted) return;
    // nothing of whoever was here before may stay
    await _phone.forgetPerson();
    await _phone.keepSeal(given.seal);
    if (!ref.mounted) return;
    ref.read(endedProvider.notifier).clear();
    ref.read(deletedProvider.notifier).clear();
    _keep(Session(token: given.token, expiresAt: given.expiresAt, server: server, me: given.me));
  }

  void _keep(Session session) {
    state = session;
    unawaited(_phone.vault.write(Phone.sessionName, session.kept, isWanted: () => state?.token == session.token));
  }

  /// The phone forgets the person at once, with or without a connection; the server is told as soon as it can be reached.
  Future<void> signOut() async {
    final session = state;
    if (session == null) return;
    await _forget();
    await _phone.vault.write(Phone.leavingName, session.leaving);
    await _end(session.token);
  }

  Future<void> _end(String token) async {
    final api = ref.read(apiProvider);
    try {
      await api.send('POST', '/auth/logout', language: ref.read(languageProvider).name, read: readNothing, token: token);
    } on ApiError catch (error) {
      if (error.isOffline || error.status >= 500) return;
    }
    await _phone.vault.delete(Phone.leavingName);
  }

  /// Deletes the account on the server, and then all of it on this phone. What the server refuses, a wrong password first of all, comes out as an
  /// [ApiError] and changes nothing.
  Future<void> deleteAccount(String password) async {
    await ref
        .read(apiProvider)
        .send('DELETE', '/me', language: ref.read(languageProvider).name, read: readNothing, body: {'password': password}, isPersonal: true);
    if (!ref.mounted) return;
    ref.read(deletedProvider.notifier).tell();
    await _forget(forGood: true);
  }

  /// The server refused this session: it was ended from another device, or the account is gone.
  void onRefused(String token) {
    if (state?.token != token) return;
    ref.read(endedProvider.notifier).tell();
    unawaited(_forget());
  }

  Future<void> _forget({bool forGood = false}) async {
    state = null;
    await _phone.forgetPerson(forGood: forGood);
  }
}

MeDto? _readMe(Object? json, String at) => readMaybe(json, (json) => MeDto.read(json, at));

final sessionProvider = NotifierProvider<SessionKeeper, Session?>(SessionKeeper.new);

/// Something about the account that has not been told yet.
class Ended extends Notifier<bool> {
  @override
  bool build() => false;

  void tell() => state = true;

  void clear() => state = false;
}

/// somebody was signed out here without asking for it
final endedProvider = NotifierProvider<Ended, bool>(Ended.new);

/// the account was deleted, as asked
final deletedProvider = NotifierProvider<Ended, bool>(Ended.new);
