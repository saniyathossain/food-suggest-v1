import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pathya/infra/copies.dart';
import 'package:pathya/infra/notes.dart';
import 'package:pathya/infra/pictures.dart';
import 'package:pathya/infra/vault.dart';
import 'package:pathya/shared/made_up.dart';

/// Everything the app keeps on this phone, opened once before the first page.
class Phone {
  Phone({
    required this.device,
    required this.vault,
    required this.copies,
    required this.pictures,
    required this.notes,
    this._session,
    this._leaving,
    this._seal,
    this._isLocked = false,
  });

  /// a number made up when the app was installed; it says nothing about the phone
  final String device;

  String? _session;
  String? _leaving;
  String? _seal;
  bool _isLocked;
  final Vault vault;
  final Copies copies;
  final Pictures pictures;
  final Notes notes;

  static const sessionName = 'session';
  static const leavingName = 'leaving';
  static const _deviceName = 'device';
  static const _sealName = 'seal';
  static const _lockName = 'lock';
  static const _installed = 'installed';

  static Future<Phone> open({void Function(String what)? onFailed}) async {
    final (support, cache) = await (getApplicationSupportDirectory(), getApplicationCacheDirectory()).wait;
    return openIn(support: support, cache: cache, store: const SecureStore(), onFailed: onFailed);
  }

  static Future<Phone> openIn({required Directory support, required Directory cache, required Store store, void Function(String what)? onFailed}) async {
    final notes = Notes(File('${support.path}/choices.json'));
    final vault = Vault(store, onFailed: onFailed);
    // the Keychain outlives an app that was removed: whoever installs it again must not find the last person there
    if (notes[_installed] == null) await vault.clear();
    final [device, session, leaving, seal, lock] = await Future.wait([_deviceName, sessionName, leavingName, _sealName, _lockName].map(vault.read));
    final known = device ?? madeUpName();
    if (device == null) await vault.write(_deviceName, known);
    notes[_installed] = 'yes';
    return Phone(
      device: known,
      session: session,
      leaving: leaving,
      seal: seal,
      isLocked: lock != null,
      vault: vault,
      copies: Copies(folder: Directory('${cache.path}/seen'), vault: vault),
      pictures: Pictures(folder: Directory('${cache.path}/pictures')),
      notes: notes,
    );
  }

  /// The session as it was put away, or null. Given once: after that the one in the app's memory counts.
  String? takeSession() {
    final session = _session;
    _session = null;
    return session;
  }

  /// a session that was ended here while the server could not be reached
  String? takeLeaving() {
    final leaving = _leaving;
    _leaving = null;
    return leaving;
  }

  /// What the server gave this phone at the last good sign-in. Sent with the next one, it keeps the wrong guesses of strangers from locking the
  /// owner out. It is sealed: nobody but the server can read an account in it.
  String? get seal => _seal;

  Future<void> keepSeal(String? seal) async {
    _seal = seal;
    if (seal != null) await vault.write(_sealName, seal);
  }

  /// whether the app asks for the owner of the phone before it shows the pages
  bool get isLocked => _isLocked;

  Future<void> lock({required bool isOn}) async {
    _isLocked = isOn;
    await (isOn ? vault.write(_lockName, 'yes') : vault.delete(_lockName));
  }

  /// Takes everything of the person off the phone, and what the opened pages tell about them. The device keeps its number, so signing in again
  /// replaces the old session on the server, and its seal; [forGood] takes that too.
  Future<void> forgetPerson({bool forGood = false}) async {
    _isLocked = false;
    if (forGood) _seal = null;
    final seal = _seal;
    await vault.clear();
    await vault.write(_deviceName, device);
    if (seal != null) await vault.write(_sealName, seal);
    await (copies.forgetOpened(), pictures.forget()).wait;
  }
}
