import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:pathya/debug/frames.dart';
import 'package:pathya/infra/api.dart';

/// One thing measured, and what it is worth: scored on the same curve as PageSpeed (Lighthouse), where [good] earns 90 and [poor] 50.
class Measure {
  const Measure({
    required this.name,
    required this.value,
    required this.shown,
    required this.good,
    required this.poor,
    required this.weight,
    required this.advice,
  });

  final String name;
  final double value;
  final String shown;
  final double good;
  final double poor;
  final int weight;

  /// what to do when it is not good
  final String advice;

  int get score => scoreOf(value, good: good, poor: poor);
}

/// 0 to 100. The curve is log-normal: near the good end small gains count little, past the poor end it falls away.
int scoreOf(double value, {required double good, required double poor}) {
  if (value <= 0) return 100;
  final width = (log(poor) - log(good)) / 1.28155;
  return (100 * _tail((log(value) - log(poor)) / width)).round().clamp(0, 100);
}

/// The share of a normal curve to the right of [at] (Abramowitz and Stegun 26.2.17).
double _tail(double at) {
  final far = 1 / (1 + 0.2316419 * at.abs());
  final sum = far * (0.319381530 + far * (-0.356563782 + far * (1.781477937 + far * (-1.821255978 + far * 1.330274429))));
  final right = exp(-at * at / 2) / sqrt(2 * pi) * sum;
  return at >= 0 ? right : 1 - right;
}

int totalOf(List<Measure> measures) {
  final weights = measures.fold(0, (sum, one) => sum + one.weight);
  return weights == 0 ? 0 : (measures.fold(0, (sum, one) => sum + one.score * one.weight) / weights).round();
}

/// What the app did since it started, and during the last test run.
class SpeedWatch extends ChangeNotifier {
  SpeedWatch({required this.frames});

  final FrameWatch frames;
  final Stopwatch _sinceStart = Stopwatch()..start();
  Duration? firstFrame;
  Duration? firstContent;

  /// per page of the last run: how many frames, how many of them slow, the longest
  Map<String, FrameCount> pages = {};

  void start() {
    frames.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => firstFrame ??= _sinceStart.elapsed);
  }

  /// the first answer has come: what it shows is on the screen with the next frame
  void onCall(Call call) {
    if (firstContent != null || call.hasFailed) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => firstContent ??= _sinceStart.elapsed)
      ..scheduleFrame();
  }

  void keep(Map<String, FrameCount> run) {
    pages = run;
    notifyListeners();
  }

  List<Measure> measure(Iterable<Call> calls) {
    final answered = [
      for (final call in calls)
        if (!call.hasFailed) call,
    ];
    final waits = [for (final call in answered) call.took.inMilliseconds]..sort();
    final bytes = answered.fold(0, (sum, call) => sum + call.answer.length);
    final ran = pages.isEmpty ? frames.count : pages.values.reduce((one, other) => one + other);
    final pictures = PaintingBinding.instance.imageCache.currentSizeBytes;
    return [
      if (firstFrame case final Duration at)
        _time('First frame, from main()', at, 400, 1500, 15, 'Do less before runApp; start what can wait after the first frame.'),
      if (firstContent case final Duration at)
        _time('First content', at, 1200, 3000, 25, 'Ask for less at the start, or show the copy kept on the phone first.'),
      Measure(
        name: 'Slow frames',
        value: ran.slowShare,
        shown: '${ran.slowShare.toStringAsFixed(1)}% of ${ran.all}',
        good: 2,
        poor: 10,
        weight: 30,
        advice: 'Over 16.7 ms. Look at the page below that has most of them: large pictures, blur, or a list that builds too much.',
      ),
      _time('Longest frame', ran.worst, 50, 150, 10, 'One stop the eye sees. Often a page built whole at once.'),
      if (waits.isNotEmpty) _time('Server answer, median', Duration(milliseconds: waits[waits.length ~/ 2]), 200, 800, 10, 'See Calls for the slowest one.'),
      Measure(
        name: 'Data read',
        value: bytes / 1024,
        shown: '${(bytes / 1024).round()} KB',
        good: 600,
        poor: 2000,
        weight: 5,
        advice: 'Ask in pages, or keep an answer and ask only if it changed.',
      ),
      Measure(
        name: 'Pictures in memory',
        value: pictures / 1048576,
        shown: '${(pictures / 1048576).toStringAsFixed(1)} MB',
        good: 40,
        poor: 90,
        weight: 5,
        advice: 'Read pictures at the width they are drawn in.',
      ),
    ];
  }

  static Measure _time(String name, Duration took, double good, double poor, int weight, String advice) =>
      Measure(name: name, value: took.inMicroseconds / 1000, shown: '${took.inMilliseconds} ms', good: good, poor: poor, weight: weight, advice: advice);
}
