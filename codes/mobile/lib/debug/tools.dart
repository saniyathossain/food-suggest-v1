import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/debug/panel.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/speed_run.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// The small round button over every page, red after a failed call, and the panel it opens. The words of the debug tools are for us, so they
/// are in English and not in the language files.
class DebugTools extends ConsumerStatefulWidget {
  const DebugTools({required this.calls, required this.speed, required this.child, super.key});

  final CallStore calls;
  final SpeedWatch speed;
  final Widget child;

  @override
  ConsumerState<DebugTools> createState() => _DebugToolsState();
}

class _DebugToolsState extends ConsumerState<DebugTools> {
  bool _isOpen = false;
  bool _isHidden = false;
  bool _isRunning = false;
  bool _hasRun = false;
  final _app = GlobalKey();

  Future<void> _run() async {
    setState(() {
      _isOpen = false;
      _isRunning = true;
    });
    await runSpeedTest(ref, widget.speed, _app.currentContext!);
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _hasRun = true;
      _isOpen = true;
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(key: _app, excluding: _isOpen, child: widget.child),
      if (!_isOpen && !_isHidden && !_isRunning)
        Positioned(
          top: MediaQuery.paddingOf(context).top + Space.xs,
          // beside the search, which stands at the very end
          right: Space.sm + 52,
          child: _Button(
            calls: widget.calls,
            onPressed: () => setState(() {
              _hasRun = false;
              _isOpen = true;
            }),
          ),
        ),
      if (_isOpen)
        Positioned.fill(
          // the tools stand above the pages' own overlay, which fields and selected text need
          child: Overlay.wrap(
            child: DebugPanel(
              calls: widget.calls,
              speed: widget.speed,
              opensSpeed: _hasRun,
              onRun: _run,
              onClose: () => setState(() => _isOpen = false),
              onHide: () => setState(() {
                _isOpen = false;
                _isHidden = true;
              }),
            ),
          ),
        ),
    ],
  );
}

class _Button extends StatelessWidget {
  const _Button({required this.calls, required this.onPressed});

  final CallStore calls;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return ListenableBuilder(
      listenable: calls,
      builder: (context, _) => Press(
        label: 'Open the debug tools',
        onPressed: onPressed,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: calls.isInTrouble ? palette.avoid : palette.mainKey),
            child: SizedBox.square(
              dimension: 36,
              child: Center(child: Glyph(Glyphs.flash, size: 18, color: calls.isInTrouble ? palette.primaryForeground : palette.mainKeyInk)),
            ),
          ),
        ),
      ),
    );
  }
}
