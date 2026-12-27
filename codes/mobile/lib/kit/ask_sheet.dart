import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';

/// Asks before something that cannot be taken back: our own sheet from the bottom, with the safe answer always there. A press beside it, or a
/// swipe down, is a no. A question about something harmless is not [isGrave].
Future<bool> askFirst(BuildContext context, {required String title, required String body, required String yes, required String no, bool isGrave = true}) async {
  final answer = await openSheet<bool>(
    context,
    away: no,
    builder: (context) {
      final look = Look.of(context);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(header: true, child: Text(title, style: look.title)),
            const SizedBox(height: Space.sm),
            Text(body, style: look.body.copyWith(color: look.palette.mutedForeground)),
            const SizedBox(height: Space.xl),
            WordKey(words: yes, kind: isGrave ? KeyKind.grave : KeyKind.main, onPressed: () => Navigator.pop(context, true)),
            const SizedBox(height: Space.sm),
            WordKey(words: no, kind: KeyKind.soft, onPressed: () => Navigator.pop(context, false)),
          ],
        ),
      );
    },
  );
  return answer ?? false;
}
