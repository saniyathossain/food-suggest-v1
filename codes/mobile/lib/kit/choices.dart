import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// A closed list of a few: every choice in sight on one track, a raised drop under the chosen one that glides to the next. Words too long for
/// their share of the track, as with large text, are never cut: the choices become chips on as many lines as they need.
class Choices<Value> extends StatelessWidget {
  const Choices({required this.options, required this.chosen, required this.onChosen, this.glyphs = const {}, super.key});

  final Map<Value, String> options;
  final Value chosen;
  final ValueChanged<Value> onChosen;

  /// a sign before the words of some of them
  final Map<Value, String> glyphs;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) =>
        _fits(context, (room.maxWidth - 2 * _edge) / options.length) ? _track(context) : Picks(options: options, chosen: {chosen}, onPressed: onChosen),
  );

  static const double _edge = 3;

  bool _fits(BuildContext context, double share) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1);
    final fits = options.entries.every((option) {
      painter
        ..text = TextSpan(text: option.value, style: Look.of(context).small)
        ..layout();
      final sign = glyphs.containsKey(option.key) ? scaler.scale(_Choice.sign) + _Choice.gap : 0;
      return painter.width + sign <= share - 2 * _edge;
    });
    painter.dispose();
    return fits;
  }

  Widget _track(BuildContext context) {
    final look = Look.of(context);
    final at = options.keys.toList().indexOf(chosen);
    final last = options.length - 1;
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.track, borderRadius: BorderRadius.circular(Corner.full)),
      child: Padding(
        padding: const EdgeInsets.all(_edge),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(last == 0 ? 0 : at / last * 2 - 1, 0),
                duration: paceOf(context, Pace.page),
                curve: const Cubic(0.32, 0.72, 0, 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / options.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: look.palette.boneHi, borderRadius: BorderRadius.circular(Corner.full)),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final option in options.entries)
                  Expanded(
                    child: Press(
                      onPressed: () => onChosen(option.key),
                      isSelected: option.key == chosen,
                      child: _Choice(
                        words: option.value,
                        glyph: glyphs[option.key],
                        color: option.key == chosen ? look.palette.foreground : look.palette.mutedForeground,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.words, required this.glyph, required this.color});

  final String words;
  final String? glyph;
  final Color color;

  static const double sign = 17;
  static const double gap = 6;

  @override
  Widget build(BuildContext context) => Center(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [
        if (glyph != null) Glyph(glyph!, size: sign, color: color, growsWithText: true),
        Flexible(
          child: Text(
            words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Look.of(context).small.copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}
