import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// Anything that is pressed: it answers the finger at once, and is at least as large as one. On an iPhone it gives way; on Android ink runs over
/// it where [ink] says how far.
class Press extends StatefulWidget {
  const Press({required this.onPressed, required this.child, this.label, this.isSelected, this.ink, super.key});

  final VoidCallback onPressed;
  final Widget child;

  /// for the screen reader, when the child has no words of its own
  final String? label;
  final bool? isSelected;
  final InkRoom? ink;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  Offset? _touched;

  void _hold(Offset? at) => setState(() => _touched = at);

  @override
  Widget build(BuildContext context) {
    final least = fingerOf(context);
    final ink = context.isAndroid ? widget.ink : null;
    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      selected: widget.isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (finger) => _hold(finger.localPosition),
        onTapUp: (_) => _hold(null),
        onTapCancel: () => _hold(null),
        onTap: widget.onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: least, minHeight: least),
          child: ink != null
              ? InkSpread(ink: ink, touched: _touched, child: widget.child)
              : AnimatedScale(scale: _touched != null ? 0.96 : 1, duration: paceOf(context, Pace.quick), curve: Curves.easeOut, child: widget.child),
        ),
      ),
    );
  }
}
