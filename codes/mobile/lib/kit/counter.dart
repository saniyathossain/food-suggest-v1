import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/forms.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';

/// A number counted or typed: a pill with a minus, the figure and a plus. A key that is held keeps counting.
class Counter extends StatefulWidget {
  const Counter({
    required this.value,
    required this.most,
    required this.label,
    required this.less,
    required this.more,
    required this.onChanged,
    this.least = 1,
    this.step = 1,
    this.unit = '',
    super.key,
  });

  final int value;
  final int least;
  final int most;

  /// how much one press adds or takes
  final int step;

  /// written after the figure
  final String unit;

  /// what is counted, and what its two keys say to a screen reader
  final String label;
  final String less;
  final String more;
  final ValueChanged<int> onChanged;

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  final _written = TextEditingController();
  final _focus = FocusNode();
  Timer? _held;

  static const _wait = Duration(milliseconds: 380);
  static const _every = Duration(milliseconds: 90);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => _focus.hasFocus ? null : _show());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show();
  }

  @override
  void didUpdateWidget(Counter old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && old.value != widget.value) _show();
  }

  @override
  void dispose() {
    _held?.cancel();
    _written.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show() => _written.text = digits('${widget.value}', isBangla: Look.of(context).language.isBangla);

  void _count(int way) {
    final next = (widget.value + way * widget.step).clamp(widget.least, widget.most);
    if (next != widget.value) widget.onChanged(next);
  }

  void _hold(int way) {
    _held?.cancel();
    _held = Timer(_wait, () => _held = Timer.periodic(_every, (_) => _count(way)));
  }

  void _letGo() => _held?.cancel();

  void _onTyped(String words) {
    final typed = int.tryParse(latinDigits(words.trim()));
    if (typed != null && typed >= widget.least && typed <= widget.most) widget.onChanged(typed);
  }

  Widget _key(int way, String glyph, String label, {required bool isOver}) {
    final palette = Look.of(context).palette;
    return Semantics(
      container: true,
      button: true,
      enabled: !isOver,
      label: label,
      onTap: () => _count(way),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (_) => _hold(way),
        onTapUp: (_) => _letGo(),
        onTapCancel: _letGo,
        onTap: () {
          _focus.unfocus();
          _count(way);
        },
        child: SizedBox.square(
          dimension: fingerOf(context),
          child: Center(child: Glyph(glyph, size: 18, color: isOver ? palette.faintForeground : palette.foreground)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final even = look.strong.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final scaled = MediaQuery.textScalerOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _key(-1, Glyphs.minus, widget.less, isOver: widget.value <= widget.least),
          SizedBox(
            width: max(fingerOf(context), scaled.scale(42)),
            child: Semantics(
              container: true,
              label: widget.label,
              child: TextField(
                controller: _written,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                onChanged: _onTyped,
                onTapOutside: (_) => _focus.unfocus(),
                style: even,
                cursorColor: look.palette.primary,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  // the figure in the middle of a line as high as the keys
                  contentPadding: EdgeInsets.symmetric(vertical: max(0, (fingerOf(context) - scaled.scale(even.fontSize! * even.height!)) / 2)),
                  constraints: BoxConstraints(minHeight: fingerOf(context)),
                ),
              ),
            ),
          ),
          if (widget.unit.isNotEmpty)
            Flexible(
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.unit, style: look.small.copyWith(color: look.palette.mutedForeground)),
                ),
              ),
            ),
          _key(1, Glyphs.add, widget.more, isOver: widget.value >= widget.most),
        ],
      ),
    );
  }
}
