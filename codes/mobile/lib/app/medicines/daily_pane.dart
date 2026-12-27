import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/time_sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/daily.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';

/// eight in the morning
const _usual = 8 * 60;

/// The times this phone reminds of every day, for everybody and without an account. The phone is asked for its leave with the first one.
class DailyPane extends ConsumerStatefulWidget {
  const DailyPane({super.key});

  @override
  ConsumerState<DailyPane> createState() => _DailyPaneState();
}

class _DailyPaneState extends ConsumerState<DailyPane> {
  bool _wasRefused = false;

  Future<void> _add() async {
    final translate = ref.read(translateProvider);
    final time = await pickTime(context, title: translate('app.daily.pick'), done: translate('app.daily.done'), start: _usual);
    if (time == null || !mounted) return;
    final isAllowed = await ref.read(dailyProvider.notifier).add(time);
    if (!mounted) return;
    ref.invalidate(mayRingProvider);
    setState(() => _wasRefused = !isAllowed);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final times = ref.watch(dailyProvider).value;
    if (times == null) return const SizedBox.shrink();
    final mayRing = times.isEmpty || (ref.watch(mayRingProvider).value ?? true);
    return Pane(
      title: translate('app.daily.title'),
      glyph: Glyphs.bell,
      lead: translate('app.daily.lead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          for (final (at, time) in times.indexed) ...[
            if (at > 0) const Hairline(),
            _Time(
              time: clock(timeOf(time), isBangla: look.language.isBangla),
              onRemove: () => ref.read(dailyProvider.notifier).remove(time),
            ),
          ],
          if (_wasRefused || !mayRing) ...[
            Semantics(
              liveRegion: true,
              child: SignedWords(glyph: Glyphs.warning, words: translate('app.remind.blocked'), color: look.palette.limitInk),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: WordKey(
                words: translate('app.remind.settings'),
                glyph: Glyphs.bell,
                kind: KeyKind.soft,
                onPressed: () => unawaited(ref.read(bellProvider).openSettings()),
              ),
            ),
          ],
          if (times.length < mostDaily)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: WordKey(words: translate('app.daily.add'), glyph: Glyphs.add, kind: KeyKind.soft, onPressed: _add),
            )
          else
            Text(translate('app.daily.full', {'n': mostDaily}), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}

class _Time extends ConsumerWidget {
  const _Time({required this.time, required this.onRemove});

  final String time;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Row(
      children: [
        Expanded(child: Text(time, style: look.strong)),
        Press(
          label: ref.watch(translateProvider)('app.daily.remove', {'time': time}),
          onPressed: onRemove,
          child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.remove, size: 20, color: look.palette.mutedForeground)),
        ),
      ],
    );
  }
}
