import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// A row that leads to another page.
class WayRow extends StatelessWidget {
  const WayRow({required this.glyph, required this.name, required this.onPressed, this.note = '', super.key});

  final String glyph;
  final String name;
  final String note;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      ink: InkRoom.inset,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          spacing: Space.md,
          children: [
            Glyph(glyph, size: 22, color: look.palette.foreground, growsWithText: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: look.strong),
                  if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: look.palette.mutedForeground)),
                ],
              ),
            ),
            Glyph(Glyphs.next, size: 18, color: look.palette.faintForeground),
          ],
        ),
      ),
    );
  }
}
