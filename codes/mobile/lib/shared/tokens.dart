import 'dart:ui' show Color;

/// Sizes, corners and durations: the same steps as on the web (styles/tokens.css). Colours are in generated/palette.dart.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class Corner {
  static const double sm = 7;
  static const double md = 12;
  static const double lg = 20;
  static const double pane = 28;
  static const double full = 999;
}

abstract final class Pace {
  static const quick = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 240);
  static const page = Duration(milliseconds: 320);
  static const dock = Duration(milliseconds: 460);
  static const light = Duration(milliseconds: 1900);
}

/// The smallest thing a finger is asked to hit.
const double touchTarget = 44;

/// "#ff9f0a" as the database keeps a condition's colour; null when it is written another way.
Color? toneFrom(String written) {
  final value = written.length == 7 && written.startsWith('#') ? int.tryParse(written.substring(1), radix: 16) : null;
  return value == null ? null : Color.fromARGB(255, value >> 16, value >> 8 & 0xFF, value & 0xFF);
}
