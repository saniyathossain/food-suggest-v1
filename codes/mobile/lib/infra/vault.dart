import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where a word can be put away under a name.
abstract interface class Store {
  Future<String?> read(String name);
  Future<void> write(String name, String value);
  Future<void> delete(String name);
  Future<void> clear();
}

/// The Keychain of an iPhone, the Keystore of Android: encrypted by the system, readable only while the phone is unlocked, never copied to a
/// backup or another phone.
class SecureStore implements Store {
  const SecureStore();

  static const _storage = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device));

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) => _storage.write(key: name, value: value);

  @override
  Future<void> delete(String name) => _storage.delete(key: name);

  @override
  Future<void> clear() => _storage.deleteAll();
}

/// The one place for what belongs to a person: the session and the kept copies of their plan. One thing is done after another, so nothing written
/// late survives a wipe. A phone that refuses to open it is treated as one with nothing in it.
class Vault {
  Vault(this._store, {this.onFailed});

  final Store _store;
  final void Function(String what)? onFailed;
  Future<void> _last = Future.value();

  Future<Value?> _after<Value>(String what, Future<Value?> Function() act) {
    final done = _last
        .then((_) => act())
        .then<Value?>(
          (value) => value,
          onError: (Object error) {
            onFailed?.call('$what: ${error is PlatformException ? error.code : error.runtimeType}');
            return null;
          },
        );
    _last = done.then((_) {});
    return done;
  }

  Future<String?> read(String name) => _after('read', () => _store.read(name));

  /// Only while [isWanted] still holds when its turn comes.
  Future<void> write(String name, String value, {bool Function()? isWanted}) => _after<void>('write', () async {
    if (isWanted?.call() ?? true) await _store.write(name, value);
  });

  Future<void> delete(String name) => _after<void>('delete', () => _store.delete(name));

  Future<void> clear() => _after<void>('clear', _store.clear);
}

/// Text is a tenth of its size when packed, and the Keychain is made for small things.
String packed(Uint8List bytes) => base64Encode(gzip.encode(bytes));

Uint8List? unpacked(String text) {
  try {
    return Uint8List.fromList(gzip.decode(base64Decode(text)));
  } on FormatException {
    return null;
  }
}
