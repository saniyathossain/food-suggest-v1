import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';

/// Asks before something that cannot be taken back: our own sheet from the bottom, with the safe answer always there. A press beside it, or a
/// swipe down, is a no.
Future<bool> askFirst(BuildContext context, {required String title, required String body, required String yes, required String no}) async {
  final answer = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    barrierLabel: no,
    backgroundColor: Look.of(context).palette.popover,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.pane))),
    builder: (context) {
      final look = Look.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(header: true, child: Text(title, style: look.title)),
              const SizedBox(height: Space.sm),
              Text(body, style: look.body.copyWith(color: look.palette.mutedForeground)),
              const SizedBox(height: Space.xl),
              WordKey(words: yes, kind: KeyKind.grave, onPressed: () => Navigator.pop(context, true)),
              const SizedBox(height: Space.sm),
              WordKey(words: no, kind: KeyKind.soft, onPressed: () => Navigator.pop(context, false)),
            ],
          ),
        ),
      );
    },
  );
  return answer ?? false;
}
