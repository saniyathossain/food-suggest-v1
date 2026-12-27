import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pathya/domain/masking.dart';

enum LogLevel { info, warning, error }

class LogLine {
  const LogLine(this.at, this.level, this.what, this.about);

  final DateTime at;
  final LogLevel level;
  final String what;

  /// already masked
  final Object? about;

  /// in the form of the backend's own log
  @override
  String toString() =>
      '[${at.toIso8601String().substring(0, 19).replaceFirst('T', ' ')}] ${level.name.toUpperCase()}: $what${about == null ? '' : ' ${jsonEncode(about)}'}';
}

/// The last lines of the log, in memory only. A production build is made with [isOn] false and keeps nothing.
class Logger extends ChangeNotifier {
  Logger({required this.isOn});

  static const _most = 300;

  final bool isOn;
  final Queue<LogLine> _lines = Queue();
  bool _isGone = false;

  Iterable<LogLine> get lines => _lines;

  void info(String what, [Object? about]) => _note(LogLevel.info, what, about);

  void warning(String what, [Object? about]) => _note(LogLevel.warning, what, about);

  void error(String what, [Object? about]) => _note(LogLevel.error, what, about);

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  void _note(LogLevel level, String what, Object? about) {
    if (!isOn) return;
    if (_lines.length == _most) _lines.removeLast();
    _lines.addFirst(LogLine(DateTime.now(), level, what, masked(about)));
    // a line can be written while a page is being built: tell the panel after that
    scheduleMicrotask(() {
      if (!_isGone) notifyListeners();
    });
  }

  @override
  void dispose() {
    _isGone = true;
    super.dispose();
  }
}
