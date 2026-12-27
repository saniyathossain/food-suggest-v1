import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// One of a longer list, on our own sheet from the bottom, with a tick on the one that holds now. Null when it is put away without a choice.
Future<Value?> pickOne<Value extends Object>(BuildContext context, {required String title, required Map<Value, String> options, required Value? chosen}) =>
    showModalBottomSheet<Value>(
      context: context,
      isScrollControlled: true,
      barrierLabel: title,
      backgroundColor: Look.of(context).palette.popover,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.pane))),
      builder: (context) {
        final look = Look.of(context);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(header: true, child: Text(title, style: look.title)),
                  const SizedBox(height: Space.sm),
                  for (final (at, MapEntry(key: value, value: words)) in options.entries.indexed) ...[
                    if (at > 0) const Hairline(),
                    Press(
                      onPressed: () => Navigator.pop(context, value),
                      isSelected: value == chosen,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.md),
                        child: Row(
                          spacing: Space.md,
                          children: [
                            Expanded(child: Text(words, style: look.body)),
                            if (value == chosen) Glyph(Glyphs.tick, size: 20, color: look.palette.primary),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

/// A row with a name and what is chosen for it; a press opens the list of [options].
class PickRow<Value extends Object> extends StatelessWidget {
  const PickRow({required this.name, required this.options, required this.chosen, required this.onChosen, super.key});

  final String name;
  final Map<Value, String> options;
  final Value? chosen;
  final ValueChanged<Value> onChosen;

  Future<void> _open(BuildContext context) async {
    final picked = await pickOne(context, title: name, options: options, chosen: chosen);
    if (picked != null && picked != chosen) onChosen(picked);
  }

  @override
  Widget build(BuildContext context) => ChosenRow(name: name, words: options[chosen] ?? '', onPressed: () => _open(context));
}

/// The row by itself, for a choice that is made on a page of its own.
class ChosenRow extends StatelessWidget {
  const ChosenRow({required this.name, required this.words, required this.onPressed, super.key});

  final String name;
  final String words;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Press(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          spacing: Space.sm,
          children: [
            Expanded(
              child: Ends(
                start: Text(name, style: look.body),
                end: Text(words, style: look.body.copyWith(color: palette.mutedForeground)),
              ),
            ),
            Glyph(Glyphs.down, size: 18, color: palette.mutedForeground),
          ],
        ),
      ),
    );
  }
}
