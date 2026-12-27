import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// A list of which any number may be true: a chip for each, with a tick on the chosen ones, as many to a line as fit.
class Picks<Value> extends StatelessWidget {
  const Picks({required this.options, required this.chosen, required this.onPressed, this.glyphs = const {}, super.key});

  final Map<Value, String> options;

  /// a sign before the words, where the tick comes once it is chosen
  final Map<Value, String> glyphs;
  final Set<Value> chosen;
  final ValueChanged<Value> onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Wrap(
      spacing: Space.sm,
      children: [
        for (final MapEntry(key: value, value: words) in options.entries)
          Press(
            onPressed: () => onPressed(value),
            isSelected: chosen.contains(value),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: paceOf(context, Pace.quick),
                // lines of chips taller than a touch target, as with large text, still keep apart
                margin: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: chosen.contains(value) ? palette.primarySoft : palette.secondary,
                  borderRadius: BorderRadius.circular(Corner.full),
                ),
                padding: EdgeInsets.fromLTRB(chosen.contains(value) || glyphs.containsKey(value) ? 8 : 14, 7, 14, 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (chosen.contains(value))
                      const ChipTick()
                    else if (glyphs[value] case final String glyph)
                      Glyph(glyph, size: 19, color: palette.mutedForeground, growsWithText: true),
                    Flexible(
                      child: Text(words, style: look.small.copyWith(color: palette.foreground)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The tick of a chosen chip: a small drop of the accent.
class ChipTick extends StatelessWidget {
  const ChipTick({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.primary, shape: BoxShape.circle),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Glyph(Glyphs.tick, size: 13, color: palette.primaryForeground, growsWithText: true),
      ),
    );
  }
}
