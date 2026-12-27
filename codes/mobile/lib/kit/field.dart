import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// The one text field of the app: a sign, the words, and a cross that empties it once something is written. In a form it has its name above it,
/// and what is wrong with it below.
class Field extends StatefulWidget {
  const Field({
    required this.controller,
    this.hint = '',
    this.label = '',
    this.error = '',
    this.glyph,
    this.onChanged,
    this.onDone,
    this.clearLabel = '',
    this.keyboard = TextInputType.text,
    this.action = TextInputAction.search,
    this.autofill = const [],
    this.secret,
    this.isFirst = false,
    this.lines = 1,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final String label;
  final String error;
  final String? glyph;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onDone;

  /// what the cross says to a screen reader; without it there is no cross
  final String clearLabel;
  final TextInputType keyboard;
  final TextInputAction action;

  /// what the phone may fill in by itself: AutofillHints
  final Iterable<String> autofill;

  /// for a password: what the eye says while it is hidden and while it is shown
  final ({String show, String hide})? secret;

  /// the keyboard comes up with the page
  final bool isFirst;

  /// more than one for a list with a thing to a line; the field grows with what is written
  final int lines;

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label.isNotEmpty)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 6),
              child: Text(widget.label, style: look.small.copyWith(color: palette.mutedForeground)),
            ),
          ),
        // a container, or the screen reader joins the field with every line around it
        ListenableBuilder(
          listenable: widget.controller,
          // without a label the hint is its name, also once something is written over it
          builder: (_, box) => Semantics(
            container: true,
            label: widget.label.isNotEmpty
                ? widget.label
                : widget.controller.text.isEmpty
                ? null
                : widget.hint,
            child: box,
          ),
          child: _box(look),
        ),
        if (widget.error.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 6, Space.lg, 0),
              child: Text(widget.error, style: look.small.copyWith(color: palette.avoidInk)),
            ),
          ),
      ],
    );
  }

  Widget _box(Look look) {
    final palette = look.palette;
    final round = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.lines > 1 ? Corner.lg : Corner.full),
      borderSide: widget.error.isEmpty ? BorderSide.none : BorderSide(color: palette.avoid, width: 1.5),
    );
    final secret = widget.secret;
    return TextField(
      controller: widget.controller,
      autofocus: widget.isFirst,
      onChanged: widget.onChanged,
      onSubmitted: widget.onDone,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      autocorrect: false,
      enableSuggestions: false,
      obscureText: secret != null && _isHidden,
      minLines: widget.lines,
      maxLines: widget.lines > 1 ? null : 1,
      keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
      textInputAction: widget.lines > 1 ? TextInputAction.newline : widget.action,
      autofillHints: widget.autofill,
      style: look.body,
      cursorColor: palette.primary,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintMaxLines: widget.lines,
        hintStyle: look.body.copyWith(color: palette.mutedForeground),
        filled: true,
        fillColor: palette.secondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        prefixIcon: widget.glyph == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(start: Space.lg, end: 10),
                child: Glyph(widget.glyph!, size: 20, color: palette.mutedForeground, growsWithText: true),
              ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: secret != null
            ? Press(
                label: _isHidden ? secret.show : secret.hide,
                onPressed: () => setState(() => _isHidden = !_isHidden),
                child: Center(widthFactor: 1, child: Glyph(_isHidden ? Glyphs.show : Glyphs.hide, size: 20, color: palette.mutedForeground)),
              )
            : widget.clearLabel.isEmpty
            ? null
            : _Clear(controller: widget.controller, label: widget.clearLabel, onCleared: () => widget.onChanged?.call('')),
        border: round,
        enabledBorder: round,
        focusedBorder: round.copyWith(borderSide: BorderSide(color: widget.error.isEmpty ? palette.primary : palette.avoid, width: 1.5)),
      ),
    );
  }
}

class _Clear extends StatelessWidget {
  const _Clear({required this.controller, required this.label, required this.onCleared});

  final TextEditingController controller;
  final String label;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => controller.text.isEmpty
        ? const SizedBox.shrink()
        : Press(
            label: label,
            onPressed: () {
              controller.clear();
              onCleared();
            },
            child: Center(widthFactor: 1, child: Glyph(Glyphs.close, size: 18, color: Look.of(context).palette.mutedForeground)),
          ),
  );
}
