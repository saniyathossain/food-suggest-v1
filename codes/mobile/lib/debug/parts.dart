import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

String linesOf(Map<String, Object?> facts) => [for (final fact in facts.entries) '${fact.key}: ${fact.value}'].join('\n');

/// A piece of text to read closely and select from.
class Code extends StatelessWidget {
  const Code({required this.title, required this.text, super.key});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final look = Look.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.pane, borderRadius: BorderRadius.circular(Corner.lg)),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            Text(title, style: look.strong),
            SelectableText(text, style: codeStyle(context)),
          ],
        ),
      ),
    );
  }
}

TextStyle codeStyle(BuildContext context) => TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: const ['monospace', 'Potro Sans Bangla'],
  fontSize: 12,
  height: 1.45,
  color: Look.of(context).palette.foreground,
);

class RoundKey extends StatelessWidget {
  const RoundKey({required this.glyph, required this.label, required this.onPressed, super.key});

  final String glyph;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return Press(
      label: label,
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: palette.secondary),
        child: SizedBox.square(
          dimension: touchTarget,
          child: Center(child: Glyph(glyph, color: palette.foreground, size: 20)),
        ),
      ),
    );
  }
}

class WideKey extends StatelessWidget {
  const WideKey({required this.label, required this.onPressed, this.glyph, super.key});

  final String label;
  final String? glyph;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: Space.sm,
            children: [
              if (glyph != null) Glyph(glyph!, size: 18, color: look.palette.foreground, growsWithText: true),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: look.small.copyWith(color: look.palette.foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Copies what [text] gives at the moment it is pressed, and says so on the key.
class CopyKey extends StatefulWidget {
  const CopyKey({required this.label, required this.text, super.key});

  final String label;
  final String Function() text;

  @override
  State<CopyKey> createState() => _CopyKeyState();
}

class _CopyKeyState extends State<CopyKey> {
  bool _isCopied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text()));
    if (!mounted) return;
    setState(() => _isCopied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _isCopied = false);
  }

  @override
  Widget build(BuildContext context) => WideKey(glyph: _isCopied ? Glyphs.check : Glyphs.copy, label: _isCopied ? 'Copied' : widget.label, onPressed: _copy);
}
