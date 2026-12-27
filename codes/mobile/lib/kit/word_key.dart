import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// How much a key asks for attention: one main key to a page, the rest soft.
enum KeyKind { main, soft, grave }

/// A key with words on it. While it is busy it keeps its size, turns pale and cannot be pressed twice.
class WordKey extends StatelessWidget {
  const WordKey({required this.words, required this.onPressed, this.glyph, this.kind = KeyKind.main, this.isBusy = false, this.isWide = false, super.key});

  final String words;
  final VoidCallback onPressed;
  final String? glyph;
  final KeyKind kind;
  final bool isBusy;

  /// as wide as the room it stands in
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    final (fill, ink) = switch (kind) {
      KeyKind.main => (palette.mainKey, palette.mainKeyInk),
      KeyKind.soft => (palette.secondary, palette.foreground),
      KeyKind.grave => (palette.avoid.withValues(alpha: 0.14), palette.avoidInk),
    };
    return IgnorePointer(
      ignoring: isBusy,
      child: AnimatedOpacity(
        opacity: isBusy ? 0.55 : 1,
        duration: paceOf(context, Pace.quick),
        child: Press(
          ink: InkRoom.pill,
          onPressed: onPressed,
          child: DecoratedBox(
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(Corner.full)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.md),
              child: Row(
                mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: Space.sm,
                children: [
                  if (glyph != null) Glyph(glyph!, size: 18, color: ink, growsWithText: true),
                  Flexible(
                    child: Text(
                      words,
                      textAlign: TextAlign.center,
                      style: look.strong.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
