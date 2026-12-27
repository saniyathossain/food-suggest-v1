import 'package:flutter/services.dart';

/// Whether the phone still protects what an app keeps on it.
enum PhoneState {
  sound,

  /// rooted or jailbroken
  opened,

  /// no phone at all, but a program that plays one
  emulator,
}

/// What the phone itself knows and an app can only ask.
abstract interface class Guard {
  Future<PhoneState> look();

  /// whether this phone has a code, a face or a finger set up
  Future<bool> canAsk();

  /// Shows the phone's own question, with [reason] in it. True once the owner of the phone has answered it.
  Future<bool> ask(String reason);
}

/// A few lines of our own on each phone (Guard.swift, Guard.kt) in place of a package.
class PhoneGuard implements Guard {
  const PhoneGuard();

  static const _phone = MethodChannel('pathya/guard');

  Future<Object?> _call(String what, [String? about]) async {
    try {
      return await _phone.invokeMethod<Object?>(what, about);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<PhoneState> look() async => switch (await _call('look')) {
    'opened' => PhoneState.opened,
    'emulator' => PhoneState.emulator,
    _ => PhoneState.sound,
  };

  @override
  Future<bool> canAsk() async => await _call('canAsk') == true;

  @override
  Future<bool> ask(String reason) async => await _call('ask', reason) == true;
}
