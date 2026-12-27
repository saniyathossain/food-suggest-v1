import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// A list of which any number may be true: a chip for each, with a tick on the chosen ones, as many to a line as fit.
class Picks<Value> extends StatelessWidget {
  const Picks({required this.options, required this.chosen, required this.onPressed, super.key});

  final Map<Value, String> options;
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (chosen.contains(value)) Glyph(Glyphs.tick, size: 16, color: palette.primary, growsWithText: true),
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
