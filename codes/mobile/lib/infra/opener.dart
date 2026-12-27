import 'package:flutter/services.dart';

/// Hands an address to the phone, which opens it in the app it belongs to.
abstract interface class Opener {
  /// false when the phone could not
  Future<bool> open(Uri address);
}

/// A few lines of our own on each phone (AppDelegate.swift, MainActivity.kt) in place of a package.
class PhoneOpener implements Opener {
  const PhoneOpener();

  static const _phone = MethodChannel('pathya/opener');

  @override
  Future<bool> open(Uri address) async {
    try {
      return await _phone.invokeMethod<bool>('open', '$address') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
