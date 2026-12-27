import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// Our own sheet from the bottom. A press beside it, or a swipe down, puts it away; on Android it carries the handle people look for there.
/// [away] is what the space beside it says to a screen reader.
Future<Value?> openSheet<Value>(BuildContext context, {required String away, required WidgetBuilder builder}) => showModalBottomSheet<Value>(
  context: context,
  isScrollControlled: true,
  barrierLabel: away,
  backgroundColor: Look.of(context).palette.popover,
  constraints: const BoxConstraints(maxWidth: 560),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.pane))),
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (context.isAndroid) const _Handle(),
        Flexible(child: Builder(builder: builder)),
      ],
    ),
  ),
);

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.lg),
    child: DecoratedBox(
      decoration: BoxDecoration(color: Look.of(context).palette.mutedForeground.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(Corner.full)),
      child: const SizedBox(width: 32, height: 4),
    ),
  );
}
