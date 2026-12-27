import 'package:flutter/scheduler.dart';

/// Frames counted over some time.
class FrameCount {
  const FrameCount({this.all = 0, this.slow = 0, this.worst = Duration.zero});

  final int all;
  final int slow;

  /// the longest time one frame took to build or to draw
  final Duration worst;

  double get slowShare => all == 0 ? 0 : slow / all * 100;

  FrameCount operator +(FrameCount other) => FrameCount(all: all + other.all, slow: slow + other.slow, worst: worst > other.worst ? worst : other.worst);
}

/// Counts the frames that took longer than a 60 Hz screen gives them.
class FrameWatch {
  static const _budget = Duration(microseconds: 16667);

  FrameCount count = const FrameCount();

  void start() => SchedulerBinding.instance.addTimingsCallback((timings) => timings.map((one) => (one.buildDuration, one.rasterDuration)).forEach(note));

  void note((Duration, Duration) frame) {
    final longer = frame.$1 > frame.$2 ? frame.$1 : frame.$2;
    count += FrameCount(all: 1, slow: longer > _budget ? 1 : 0, worst: longer);
  }

  void clear() => count = const FrameCount();
}
