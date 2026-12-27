import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/curve.dart';
import 'package:pathya/kit/charts/scale.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// One line of a trend: a value for each column, null where there is none.
typedef TrendLine = ({String label, Color color, List<double?> values});

/// Figures over time as soft lines, with a wash under a single one and a dashed line for what they are measured against. A column without a figure
/// stays empty: the line crosses it faintly, nothing is made up. A finger on it shows that column's figures; a screen reader hears all of them.
class Trend extends StatefulWidget {
  const Trend({
    required this.lines,
    required this.names,
    required this.write,
    required this.label,
    this.ticks = const [],
    this.height = 180,
    this.limit,
    this.mark,
    this.marked,
    super.key,
  });

  final List<TrendLine> lines;

  /// each column's name in full, and what stands under it ('' for nothing)
  final List<String> names;
  final List<String> ticks;
  final String Function(double value) write;
  final String label;
  final double height;
  final ({double value, String label})? limit;

  /// How a step at the left is written. With it the graph starts at zero; without it the lines fill the height, from edge to edge.
  final String Function(double value)? mark;

  /// the column to mark while no finger is on it; the last figure by default
  final int? marked;

  @override
  State<Trend> createState() => _TrendState();
}

class _TrendState extends State<Trend> {
  int? _pointed;

  void _point(double x, _Columns columns) {
    final at = columns.at(x);
    if (at != _pointed) setState(() => _pointed = at);
  }

  String get _spoken => [
    widget.label,
    for (final (at, name) in widget.names.indexed)
      if (_saidAt(at) case final String said when said.isNotEmpty) '$name: $said',
  ].join('. ');

  String _saidAt(int at) => [
    for (final line in widget.lines)
      if (line.values[at] case final double value) widget.lines.length > 1 ? '${line.label} ${widget.write(value)}' : widget.write(value),
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    final small = look.tab.copyWith(color: palette.mutedForeground);
    final pointed = _pointed;
    final values = [for (final line in widget.lines) ...line.values.nonNulls];
    if (values.isEmpty) return const SizedBox.shrink();
    final scale = widget.mark == null ? Scale.around(values) : Scale.fromZero([...values, ?widget.limit?.value]);
    final gutter = _gutterOf(scale, small, scaler);
    return Semantics(
      container: true,
      label: _spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the words of the pointed column have their own line, so that no finger covers them and nothing below moves
          SizedBox(
            height: scaler.scale(22),
            child: AnimatedOpacity(
              opacity: pointed == null ? 0 : 1,
              duration: paceOf(context, Pace.quick),
              child: Text(
                pointed == null ? '' : '${widget.names[pointed]}: ${_saidAt(pointed).isEmpty ? '–' : _saidAt(pointed)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: scaler,
                style: look.small.copyWith(color: palette.foreground),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, room) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (touch) => _point(touch.localPosition.dx, _columnsIn(room, gutter)),
              onHorizontalDragStart: (touch) => _point(touch.localPosition.dx, _columnsIn(room, gutter)),
              onHorizontalDragUpdate: (touch) => _point(touch.localPosition.dx, _columnsIn(room, gutter)),
              onHorizontalDragEnd: (_) => setState(() => _pointed = null),
              onHorizontalDragCancel: () => setState(() => _pointed = null),
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(widget.lines.map((line) => line.label).join()),
                  tween: Tween(begin: 0, end: 1),
                  duration: paceOf(context, const Duration(milliseconds: 700)),
                  curve: Curves.easeOutCubic,
                  builder: (context, drawn, _) => CustomPaint(
                    size: Size(room.maxWidth, widget.height),
                    painter: _TrendPainter(
                      trend: widget,
                      scale: scale,
                      columns: _columnsIn(room, gutter),
                      drawn: drawn,
                      pointed: pointed,
                      text: small,
                      scaler: scaler,
                      ink: palette.foreground,
                      line: palette.border,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.ticks.any((tick) => tick.isNotEmpty))
            SizedBox(
              height: scaler.scale(18),
              child: LayoutBuilder(
                builder: (context, room) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (at, tick) in widget.ticks.indexed)
                      if (tick.isNotEmpty)
                        Positioned(
                          left: _columnsIn(room, gutter).middleOf(at),
                          child: FractionalTranslation(
                            translation: Offset(-_leanOf(at, widget.ticks.length), 0),
                            child: Text(tick, textScaler: scaler, style: small),
                          ),
                        ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  _Columns _columnsIn(BoxConstraints room, double gutter) =>
      _Columns(count: widget.names.length, start: gutter, width: room.maxWidth - gutter, reachesEdges: widget.mark == null);

  /// The room the steps' words need at the left, so that no line runs through them.
  double _gutterOf(Scale scale, TextStyle style, TextScaler scaler) {
    final write = widget.mark;
    if (write == null) return 0;
    var widest = 0.0;
    for (final mark in scale.marks) {
      final painter = _wordsOf(write(mark), style, scaler);
      widest = max(widest, painter.width);
      painter.dispose();
    }
    return widest + 6;
  }

  /// the words under the first and the last column lean inwards, so none leaves the pane
  static double _leanOf(int at, int count) => at == 0
      ? 0.2
      : at == count - 1
      ? 0.8
      : 0.5;
}

TextPainter _wordsOf(String words, TextStyle style, TextScaler scaler) => TextPainter(
  text: TextSpan(text: words, style: style),
  textDirection: TextDirection.ltr,
  textScaler: scaler,
)..layout();

/// Where each column stands: in the middle of its own part, or from edge to edge.
class _Columns {
  const _Columns({required this.count, required this.start, required this.width, required this.reachesEdges});

  final int count;
  final double start;
  final double width;
  final bool reachesEdges;

  /// half of the marked dot, which must not be cut
  static const double _dot = 9;

  double middleOf(int at) => start + (reachesEdges && count > 1 ? _dot + (width - 2 * _dot) * at / (count - 1) : width * (at + 0.5) / count);

  int at(double x) {
    final part = reachesEdges && count > 1 ? (x - start - _dot) / (width - 2 * _dot) * (count - 1) + 0.5 : (x - start) / width * count;
    return part.floor().clamp(0, count - 1);
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.trend,
    required this.scale,
    required this.columns,
    required this.drawn,
    required this.pointed,
    required this.text,
    required this.scaler,
    required this.ink,
    required this.line,
  });

  final Trend trend;
  final Scale scale;
  final _Columns columns;
  final double drawn;
  final int? pointed;
  final TextStyle text;
  final TextScaler scaler;
  final Color ink;
  final Color line;

  static const double _head = 14;
  static const double _foot = 6;

  double _heightOf(double value, Size size) => _head + (1 - scale.partOf(value)) * (size.height - _head - _foot);

  @override
  void paint(Canvas canvas, Size size) {
    final limit = trend.limit;
    if (trend.mark case final String Function(double) write) _grid(canvas, size, write);
    if (pointed case final int at) {
      final x = columns.middleOf(at);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height - _foot), Paint()..color = line);
    }
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-4, 0, (size.width + 8) * drawn, size.height));
    for (final one in trend.lines) {
      _line(canvas, size, one);
    }
    canvas.restore();
    if (limit != null) _limit(canvas, size, _heightOf(limit.value, size), limit.label);
  }

  void _grid(Canvas canvas, Size size, String Function(double) write) {
    for (final mark in [0.0, ...scale.marks]) {
      final y = _heightOf(mark, size);
      canvas.drawLine(Offset(columns.start, y), Offset(size.width, y), Paint()..color = line);
      if (mark == 0) continue;
      final words = _wordsOf(write(mark), text, scaler);
      words
        ..paint(canvas, Offset(columns.start - 6 - words.width, y - words.height / 2))
        ..dispose();
    }
  }

  void _line(Canvas canvas, Size size, TrendLine one) {
    final spots = <(int, Offset)>[
      for (final (at, value) in one.values.indexed)
        if (value != null) (at, Offset(columns.middleOf(at), _heightOf(value, size))),
    ];
    final stroke = Paint()
      ..color = one.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final faint = Paint()
      ..color = one.color.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final floor = size.height - _foot;
    final wash = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [one.color.withValues(alpha: 0.3), one.color.withValues(alpha: 0.02)],
      ).createShader(Rect.fromLTRB(0, _head, size.width, floor));
    for (final (index, bend) in bendsOf([for (final (_, spot) in spots) spot]).indexed) {
      final ((from, start), (to, end)) = (spots[index], spots[index + 1]);
      if (to != from + 1) {
        canvas.drawPath(bend, faint);
        continue;
      }
      if (trend.lines.length == 1) {
        final area = Path.from(bend)
          ..lineTo(end.dx, floor)
          ..lineTo(start.dx, floor)
          ..close();
        canvas.drawPath(area, wash);
      }
      canvas.drawPath(bend, stroke);
    }
    _dots(canvas, spots, one.color);
  }

  /// A day with no neighbour has no line to lie on, so it stands as a dot; the marked day always does.
  void _dots(Canvas canvas, List<(int, Offset)> spots, Color color) {
    final shown = pointed ?? trend.marked ?? spots.lastOrNull?.$1;
    for (final (index, (at, spot)) in spots.indexed) {
      final isLonely = (index == 0 || spots[index - 1].$1 != at - 1) && (index == spots.length - 1 || spots[index + 1].$1 != at + 1);
      if (at == shown) {
        canvas
          ..drawCircle(spot, 9, Paint()..color = color.withValues(alpha: 0.22))
          ..drawCircle(spot, 5, Paint()..color = color);
      } else if (isLonely) {
        canvas.drawCircle(spot, 3.5, Paint()..color = color);
      }
    }
  }

  void _limit(Canvas canvas, Size size, double y, String label) {
    final dash = Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = 1.5;
    for (var x = columns.start; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(min(x + 4, size.width), y), dash);
    }
    final words = _wordsOf(label, text, scaler);
    words
      ..paint(canvas, Offset(size.width - words.width, y - words.height - 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.drawn != drawn || old.pointed != pointed || old.trend != trend || old.columns.width != columns.width || old.ink != ink || old.scaler != scaler;
}
