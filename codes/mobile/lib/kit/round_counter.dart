import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';

enum CounterState { waiting, paused, checking, done }

/// A dial of sixty marks with an arc that runs down to the moment waited for, a bead at its head and the seconds in the middle. While the answer
/// is on its way the arc goes round; when it came, the dial closes with a check. With less motion, or a wait of minutes, the arc moves once a second.
class RoundCounter extends StatefulWidget {
  const RoundCounter({
    required this.state,
    required this.until,
    required this.pause,
    required this.label,
    this.glyph,
    this.checking = '',
    this.held = Duration.zero,
    this.size = 200,
    this.format,
    super.key,
  });

  final CounterState state;
  final DateTime until;
  final Duration pause;

  /// a sign over the figure
  final String? glyph;

  /// what is left while it is paused
  final Duration held;

  /// how wide it stands at the usual text size
  final double size;

  /// how the seconds are written, in Latin digits; as they are without it
  final String Function(int seconds)? format;

  /// what the seconds are counted to
  final String label;

  /// said while the answer is on its way
  final String checking;

  @override
  State<RoundCounter> createState() => _RoundCounterState();
}

class _RoundCounterState extends State<RoundCounter> with SingleTickerProviderStateMixin {
  /// waiting: the share of the pause that is left; checking: one turn; done: how far the ring is closed
  late final _run = AnimationController(vsync: this);
  Timer? _second;
  bool _isStill = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isStill = MediaQuery.disableAnimationsOf(context);
    _start();
  }

  @override
  void didUpdateWidget(RoundCounter old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state || old.until != widget.until || old.held != widget.held) _start();
  }

  @override
  void dispose() {
    _second?.cancel();
    _run.dispose();
    super.dispose();
  }

  Duration get _left {
    if (widget.state == CounterState.paused) return widget.held;
    final left = widget.until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  int get _seconds => (_left.inMilliseconds / 1000).ceil();

  double get _share => widget.pause == Duration.zero ? 0 : (_left.inMicroseconds / widget.pause.inMicroseconds).clamp(0, 1).toDouble();

  /// a minute's wait or more moves by less than a point in most frames: once a second is enough, and the phone rests between
  bool get _isSlow => _isStill || widget.pause >= const Duration(minutes: 1);

  void _start() {
    _second?.cancel();
    _run.stop();
    switch (widget.state) {
      case CounterState.waiting:
        _run.value = _share;
        if (!_isSlow) unawaited(_run.animateTo(0, duration: _left));
        _second = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _isSlow ? _run.value = _share : null));
      case CounterState.paused:
        _run.value = _share;
      case CounterState.checking:
        _run.value = 0;
        if (!_isStill) unawaited(_run.repeat(period: const Duration(milliseconds: 1100)));
      case CounterState.done:
        _run.value = _isStill ? 1 : 0;
        if (!_isStill) unawaited(_run.animateTo(1, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic));
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    final isDone = widget.state == CounterState.done;
    final hasFigure = widget.state == CounterState.waiting || widget.state == CounterState.paused;
    final tone = switch (widget.state) {
      CounterState.done => palette.recommended,
      CounterState.paused => palette.mutedForeground,
      _ => palette.primary,
    };
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    final seconds = digits(widget.format?.call(_seconds) ?? '$_seconds', isBangla: look.language.isBangla);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: switch (widget.state) {
        CounterState.waiting || CounterState.paused => '$seconds ${widget.label}',
        CounterState.checking => widget.checking,
        CounterState.done => '',
      },
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _Dial(
            run: _run,
            state: widget.state,
            tone: tone,
            track: palette.track,
            mark: palette.foreground.withValues(alpha: 0.26),
            bead: palette.card,
          ),
          child: SizedBox.square(
            // large text needs a larger dial, as far as a small phone has room for it
            dimension: min(MediaQuery.textScalerOf(context).scale(widget.size), widget.size * 1.32),
            child: Padding(
              padding: EdgeInsets.all(widget.size * 0.19),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: paceOf(context, const Duration(milliseconds: 240)),
                  child: Column(
                    key: ValueKey(widget.state),
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      if (isDone ? Glyphs.tick : widget.glyph case final String sign) Glyph(sign, size: isDone ? 56 : 22, color: tone),
                      if (hasFigure) RollingFigure(seconds, style: look.largeTitle.copyWith(fontSize: 52, height: 1)),
                      if (!isDone)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 118),
                          child: Text(hasFigure ? widget.label : widget.checking, style: quiet, textAlign: TextAlign.center),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A figure whose digits roll, each by itself, and only those that change.
class RollingFigure extends StatelessWidget {
  const RollingFigure(this.figure, {required this.style, super.key});

  final String figure;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final letters = figure.characters.toList();
    final even = style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: figure,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (at, letter) in letters.indexed)
            ClipRect(
              // counted from the end, so the ones stay the ones when a ten falls away
              key: ValueKey(letters.length - at),
              child: AnimatedSwitcher(
                duration: paceOf(context, const Duration(milliseconds: 320)),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (digit, shown) => FadeTransition(
                  opacity: shown,
                  child: SlideTransition(
                    position: Tween(begin: Offset(0, digit.key == ValueKey(letter) ? 0.6 : -0.6), end: Offset.zero).animate(shown),
                    child: digit,
                  ),
                ),
                child: Text(letter, key: ValueKey(letter), style: even),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dial extends CustomPainter {
  _Dial({required this.run, required this.state, required this.tone, required this.track, required this.mark, required this.bead}) : super(repaint: run);

  final Animation<double> run;
  final CounterState state;
  final Color tone;
  final Color track;
  final Color mark;
  final Color bead;

  static const _top = -pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final edge = size.width / 2;
    final wide = size.width * 0.045;
    final radius = edge * 0.84;
    final marks = Paint()
      ..color = mark
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var at = 0; at < 60; at += 1) {
      final way = Offset.fromDirection(at * pi / 30);
      canvas.drawLine(middle + way * (edge - (at % 5 == 0 ? 7 : 4)), middle + way * (edge - 1), marks);
    }
    final ring = Rect.fromCircle(center: middle, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(middle, radius, stroke..color = track);
    stroke.color = tone;
    switch (state) {
      case CounterState.waiting || CounterState.paused:
        final way = 2 * pi * run.value;
        if (way > 0) canvas.drawArc(ring, _top, way, false, stroke);
        final head = middle + Offset.fromDirection(_top + way, radius);
        canvas
          ..drawCircle(head, wide * 0.95, Paint()..color = tone)
          ..drawCircle(head, wide * 0.5, Paint()..color = bead);
      case CounterState.checking:
        canvas.drawArc(ring, _top + 2 * pi * run.value, pi * 0.45, false, stroke);
      case CounterState.done:
        canvas.drawArc(ring, _top, 2 * pi * run.value, false, stroke);
    }
  }

  @override
  bool shouldRepaint(_Dial old) => old.state != state || old.tone != tone || old.track != track || old.mark != mark || old.bead != bead;
}
