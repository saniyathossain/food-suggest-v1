import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// Picks side by side, to be moved sideways: what a list is narrowed to.
class Strip extends StatelessWidget {
  const Strip({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.sm),
    child: Row(spacing: Space.sm, children: children),
  );
}

/// One of them: on a wash of the accent while the list is narrowed to it.
class StripPick extends StatelessWidget {
  const StripPick({required this.words, required this.isOn, required this.onPressed, this.glyph, this.label, super.key});

  final String? glyph;
  final String words;
  final bool isOn;
  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Press(
      onPressed: onPressed,
      isSelected: isOn,
      label: label,
      child: Center(
        child: AnimatedContainer(
          duration: paceOf(context, Pace.quick),
          padding: EdgeInsets.fromLTRB(glyph == null ? 14 : 11, 7, 14, 7),
          decoration: BoxDecoration(color: isOn ? palette.primarySoft : palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
          child: ExcludeSemantics(
            excluding: label != null,
            child: Row(
              spacing: 7,
              children: [
                if (glyph != null) Glyph(glyph!, size: 18, color: isOn ? palette.primary : palette.mutedForeground, growsWithText: true),
                Text(
                  words,
                  style: look.small.copyWith(color: palette.foreground, fontWeight: isOn ? look.strong.fontWeight : null),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
