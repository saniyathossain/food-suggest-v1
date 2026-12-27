import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// the fill and the ink of a verdict
(Color, Color) verdictColours(Palette palette, Verdict verdict) => switch (verdict) {
  Verdict.avoid => (palette.avoid, palette.avoidInk),
  Verdict.limit => (palette.limit, palette.limitInk),
  Verdict.ok => (palette.ok, palette.okInk),
  Verdict.recommended => (palette.recommended, palette.recommendedInk),
  Verdict.unknown => (palette.faintForeground, palette.mutedForeground),
};

/// A verdict by its sign and its words, never a colour alone: "Diabetes · Go easy".
class VerdictChip extends StatelessWidget {
  const VerdictChip({required this.verdict, required this.words, this.isPressed = false, super.key});

  final Verdict verdict;
  final String words;

  /// a little higher, for a finger
  final bool isPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final (fill, ink) = verdictColours(look.palette, verdict);
    return DecoratedBox(
      decoration: BoxDecoration(color: fill.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(Corner.full)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(isPressed ? 9 : 7, isPressed ? 7 : 3, isPressed ? 13 : 10, isPressed ? 7 : 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Glyph(verdictGlyphs[verdict.wire] ?? verdictGlyphs['']!, size: 15, color: ink, growsWithText: true),
            Flexible(
              child: Text(words, style: look.small.copyWith(color: ink)),
            ),
          ],
        ),
      ),
    );
  }
}
