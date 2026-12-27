import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/infra/awake.dart';
import 'package:pathya/infra/bell.dart';
import 'package:pathya/infra/copies.dart';
import 'package:pathya/infra/guard.dart';
import 'package:pathya/infra/notes.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/infra/pictures.dart';
import 'package:pathya/infra/vault.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/timers.dart';

// the other tests make answers with these; a real client stays out of their reach
export 'package:http/http.dart' show ClientException, Request, Response;

const testBuild = Build(variant: Variant.production, server: 'https://pathya.example', version: '0.1.0');

/// A Keychain in memory.
class MemoryStore implements Store {
  final Map<String, String> held = {};

  @override
  Future<String?> read(String name) async => held[name];

  @override
  Future<void> write(String name, String value) async => held[name] = value;

  @override
  Future<void> delete(String name) async => held.remove(name);

  @override
  Future<void> clear() async => held.clear();
}

/// Copies that never touch a disk: real files do not move in the false time of a widget test.
class NoCopies extends Copies {
  NoCopies(Vault vault) : super(folder: Directory('/nowhere'), vault: vault);

  @override
  Future<Copy?> read(String name, {required bool isPersonal}) async => null;

  @override
  Future<void> write(String name, Copy copy, {required bool isPersonal, bool Function()? isWanted}) async {}

  @override
  Future<void> forgetOpened() async {}
}

/// Pictures that never come: a page test shows the sign in their place.
class NoPictures extends Pictures {
  NoPictures() : super(folder: Directory('/nowhere'));

  @override
  Future<Uint8List> read(String address, {required int width}) async => throw http.ClientException('no pictures in a test');

  @override
  Future<void> sweep() async {}

  @override
  Future<void> forget() async {}
}

/// Waits until [isSo], for what comes over a real disk: how long that takes is up to what else the computer does.
Future<void> until(bool Function() isSo) async {
  for (var tries = 0; !isSo() && tries < 500; tries += 1) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// A phone for a page test, with nobody or [session] on it.
Phone pagePhone({String? session, MemoryStore? store, bool isLocked = false}) {
  final vault = Vault(store ?? MemoryStore());
  return Phone(
    device: 'test',
    session: session,
    isLocked: isLocked,
    vault: vault,
    copies: NoCopies(vault),
    pictures: NoPictures(),
    notes: Notes(File('/nowhere/choices.json')),
  );
}

/// A phone with a disk of its own, for what is kept and wiped.
class RealPhone {
  RealPhone() : folder = Directory.systemTemp.createTempSync('pathya-phone') {
    addTearDown(() => folder.deleteSync(recursive: true));
  }

  final Directory folder;
  final MemoryStore store = MemoryStore();

  Future<Phone> open() => Phone.openIn(support: Directory('${folder.path}/support'), cache: Directory('${folder.path}/cache'), store: store);

  /// Waits until a copy with [words] lies there whole; the part file it is written to first does not count.
  Future<void> keeps(String words) => until(
    () => folder
        .listSync(recursive: true)
        .whereType<File>()
        .any((file) => !file.path.endsWith('.part') && file.existsSync() && file.readAsStringSync().contains(words)),
  );

  /// everything that lies readable on the disk
  String get readable =>
      [for (final file in folder.listSync(recursive: true).whereType<File>()) '${file.path}\n${utf8.decode(file.readAsBytesSync(), allowMalformed: true)}']
          .join('\n');
}

/// Less motion: the counter to the next try never comes to rest otherwise, and a test that waits for rest would wait for ever.
void calm(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// A bell that only remembers what it was told to ring.
class QuietBell implements Bell {
  bool isAllowed = true;
  int asked = 0;
  final Map<RingKind, List<Ring>> _set = {};

  List<Ring> get rings => _set[RingKind.meal] ?? const [];
  List<Ring> get timers => _set[RingKind.timer] ?? const [];
  List<Ring> get daily => _set[RingKind.daily] ?? const [];

  /// an Android that rings when it suits it
  bool ringsLate = false;
  int askedToBeExact = 0;

  @override
  Future<bool> ask() async {
    asked += 1;
    return isAllowed;
  }

  @override
  Future<bool> mayRing() async => isAllowed;

  @override
  Future<bool> isLate() async => ringsLate;

  @override
  Future<void> askToBeExact() async {
    askedToBeExact += 1;
    ringsLate = false;
  }

  @override
  Future<void> set(RingKind kind, List<Ring> rings) async => _set[kind] = rings;

  @override
  Future<void> openSettings() async {}
}

/// A screen that only remembers whether it was told to stay on.
class QuietScreen implements Awake {
  bool isOn = false;

  @override
  Future<void> keep({required bool isOn}) async => this.isOn = isOn;
}

/// A phone that answers its own question as [isOwner] says.
class QuietGuard implements Guard {
  QuietGuard({this.state = PhoneState.sound});

  PhoneState state;
  bool isOwner = true;
  bool hasCode = true;
  int asked = 0;

  @override
  Future<PhoneState> look() async => state;

  @override
  Future<bool> canAsk() async => hasCode;

  @override
  Future<bool> ask(String reason) async {
    asked += 1;
    return isOwner;
  }
}

/// What every app test needs: a build, a phone, and a server that answers with [answer] or cannot be reached.
List<Override> onPhone(
  Phone phone, {
  Build build = testBuild,
  Bell? bell,
  Guard? guard,
  Awake? awake,
  Future<http.Response> Function(http.Request request)? answer,
}) => [
  buildProvider.overrideWithValue(build),
  phoneProvider.overrideWithValue(phone),
  bellProvider.overrideWithValue(bell ?? QuietBell()),
  guardProvider.overrideWithValue(guard ?? QuietGuard()),
  awakeProvider.overrideWithValue(awake ?? QuietScreen()),
  networkProvider.overrideWithValue(() async => true),
  clientProvider.overrideWithValue(MockClient(answer ?? (_) async => throw http.ClientException('no server in this test'))),
];

/// An answer of the private server, kept in test/fixtures (README, "Tests").
Object? fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

/// A session as the phone keeps it, for the made-up person of the fixtures.
String keptSession({String token = 'token-of-the-test', String server = 'https://pathya.example', Duration left = const Duration(days: 30)}) =>
    jsonEncode({'token': token, 'expires_at': DateTime.now().add(left).millisecondsSinceEpoch ~/ 1000, 'server': server, 'me': fixture('me')});

http.Response jsonAnswer(Object? body, {int status = 200, Map<String, String> headers = const {}}) =>
    http.Response.bytes(Uint8List.fromList(utf8.encode(jsonEncode(body))), status, headers: {'x-request-id': '5ec199c9-5cb1', ...headers});
