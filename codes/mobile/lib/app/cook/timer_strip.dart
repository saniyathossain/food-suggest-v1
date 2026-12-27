import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/timer_dial.dart';
import 'package:pathya/app/notices.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/every_second.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/timers.dart';

/// What floats at the lower edge of every page: a notice, and the timer that ends next.
class Afloat extends StatelessWidget {
  const Afloat({super.key});

  @override
  Widget build(BuildContext context) => const Column(mainAxisSize: MainAxisSize.min, spacing: Space.sm, children: [Notices(), TimerStrip()]);
}

/// As much room at the end of a page as [Afloat] takes, so that it never lies on the last key.
class AfloatRoom extends StatelessWidget {
  const AfloatRoom({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: Space.lg),
    child: Visibility(visible: false, maintainState: true, maintainAnimation: true, maintainSize: true, child: Afloat()),
  );
}

/// The timer that ends next, on a drop of glass over any page. A press opens them all. It takes no room while nothing cooks.
class TimerStrip extends ConsumerWidget {
  const TimerStrip({super.key});

  Future<void> _open(BuildContext context, String away) => openSheet<void>(
    context,
    away: away,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        // the last one was put away: nothing is left to look at
        ref.listen(timersProvider, (_, timers) => timers.isEmpty ? Navigator.of(context).pop() : null);
        return SingleChildScrollView(padding: const EdgeInsets.all(Space.xl), child: const RunningTimers());
      },
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timers = ref.watch(timersProvider);
    final timer = firstOf(timers);
    if (timer == null) return const SizedBox(width: double.infinity);
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final others = timers.length - 1;
    return Press(
      onPressed: () => unawaited(_open(context, translate('kit.dialog.close'))),
      child: Glass(
        radius: BorderRadius.circular(Corner.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
          child: EverySecond(
            isOn: !timer.isPaused,
            builder: (context, now) {
              final isUp = timer.isUpAt(now);
              final left = clockText((timer.leftAt(now).inMilliseconds / 1000).ceil());
              return Row(
                spacing: 10,
                children: [
                  Glyph(isUp ? Glyphs.bell : Glyphs.timer, size: 20, color: isUp ? palette.recommendedInk : palette.primary, growsWithText: true),
                  Expanded(
                    child: Text(
                      '${timerName(timer, translate)}${others > 0 ? ' · +${digits('$others', isBangla: look.language.isBangla)}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: look.small,
                    ),
                  ),
                  // however large the text, the name keeps room beside the time
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 128),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isUp ? translate('cook.up') : digits(left, isBangla: look.language.isBangla),
                        style: look.strong.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
