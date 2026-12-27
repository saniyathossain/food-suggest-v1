import 'package:flutter/services.dart';

/// Keeps the screen on while somebody cooks and has no dry finger to wake it.
abstract interface class Awake {
  Future<void> keep({required bool isOn});
}

/// One line of our own on each phone (AppDelegate.swift, MainActivity.kt) in place of a package. It needs no permission.
class PhoneAwake implements Awake {
  const PhoneAwake();

  static const _phone = MethodChannel('pathya/awake');

  @override
  Future<void> keep({required bool isOn}) async {
    try {
      await _phone.invokeMethod<void>('keep', isOn);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
