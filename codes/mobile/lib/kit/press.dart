import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// Anything that is pressed: it gives way under the finger at once, and is at least as large as a finger.
class Press extends StatefulWidget {
  const Press({required this.onPressed, required this.child, this.label, this.isSelected, super.key});

  final VoidCallback onPressed;
  final Widget child;

  /// for the screen reader, when the child has no words of its own
  final String? label;
  final bool? isSelected;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _isDown = false;

  void _hold({required bool isDown}) => setState(() => _isDown = isDown);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: widget.label,
    selected: widget.isSelected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _hold(isDown: true),
      onTapUp: (_) => _hold(isDown: false),
      onTapCancel: () => _hold(isDown: false),
      onTap: widget.onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: touchTarget, minHeight: touchTarget),
        child: AnimatedScale(scale: _isDown ? 0.96 : 1, duration: paceOf(context, Pace.quick), curve: Curves.easeOut, child: widget.child),
      ),
    ),
  );
}
