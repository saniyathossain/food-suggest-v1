import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:pathya/kit/glass.dart';

/// Watches how long the phone needs to draw its first pages. One that is late too often gets plain panes instead of glass, for as long as the app is
/// open; one that keeps up is not watched any longer.
class GlassGauge extends StatefulWidget {
  const GlassGauge({required this.child, this.isOn = !kDebugMode, super.key});

  final Widget child;

  /// a debug build is slow by itself and says nothing about the phone
  final bool isOn;

  /// the first frames also prepare what later ones only use
  static const int warmUp = 40;
  static const int sample = 120;
  static const int samples = 5;
  static const lateAfter = Duration(milliseconds: 16);
  static const double tooManyLate = 0.2;

  @override
  State<GlassGauge> createState() => _GlassGaugeState();
}

class _GlassGaugeState extends State<GlassGauge> {
  bool _isPlain = false;
  bool _isWatching = false;
  int _seen = -GlassGauge.warmUp;
  int _late = 0;
  int _samples = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.isOn) return;
    _isWatching = true;
    SchedulerBinding.instance.addTimingsCallback(_onFrames);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    if (!_isWatching) return;
    _isWatching = false;
    SchedulerBinding.instance.removeTimingsCallback(_onFrames);
  }

  void _onFrames(List<FrameTiming> frames) {
    for (final frame in frames) {
      _seen++;
      if (_seen > 0 && frame.rasterDuration > GlassGauge.lateAfter) _late++;
    }
    if (_seen < GlassGauge.sample) return;
    final isTooSlow = _late / _seen > GlassGauge.tooManyLate;
    _seen = 0;
    _late = 0;
    _samples++;
    if (isTooSlow || _samples == GlassGauge.samples) _stop();
    if (isTooSlow && mounted) setState(() => _isPlain = true);
  }

  @override
  Widget build(BuildContext context) => PlainGlass(isPlain: _isPlain, child: widget.child);
}
