import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/field.dart';

/// A field of a longer form that keeps its own controller: it begins with [start] and tells every change.
class TypedField extends StatefulWidget {
  const TypedField({
    required this.start,
    required this.label,
    required this.onChanged,
    this.error = '',
    this.hint = '',
    this.keyboard = TextInputType.text,
    this.lines = 1,
    super.key,
  });

  final String start;
  final String label;
  final ValueChanged<String> onChanged;
  final String error;
  final String hint;
  final TextInputType keyboard;
  final int lines;

  @override
  State<TypedField> createState() => _TypedFieldState();
}

class _TypedFieldState extends State<TypedField> {
  late final _typed = TextEditingController(text: widget.start);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Field(
    controller: _typed,
    label: widget.label,
    error: widget.error,
    hint: widget.hint,
    keyboard: widget.keyboard,
    action: TextInputAction.next,
    lines: widget.lines,
    onChanged: widget.onChanged,
  );
}
