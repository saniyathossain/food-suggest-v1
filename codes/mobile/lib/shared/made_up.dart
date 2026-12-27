import 'dart:math';

final _random = Random.secure();

/// A name nobody can guess, of 32 letters and digits: it says nothing about the phone or the person.
String madeUpName() => [for (var at = 0; at < 16; at += 1) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
