import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/start_keys.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/timers.dart';

/// "Step 3", or that it is the cook's own.
String timerName(CookTimer timer, Translate translate) => timer.step == null ? translate('cook.ownName') : translate('cook.stepName', {'n': timer.step! + 1});

/// Every timer that runs, one under the other.
class RunningTimers extends ConsumerWidget {
  const RunningTimers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final timers = ref.watch(timersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.md,
      children: [
        for (final (at, timer) in timers.indexed) ...[if (at > 0) const Hairline(), TimerDial(timer: timer, key: ValueKey(timer.place))],
        if (ref.watch(mayRingProvider).value == false)
          Text(ref.watch(translateProvider)('cook.mayNotRing'), style: look.small.copyWith(color: look.palette.mutedForeground)),
      ],
    );
  }
}

/// One cooking timer: the round counter with its keys beside it, or under it where the room is small. When it rings the dial closes and says what to
/// look at.
class TimerDial extends ConsumerWidget {
  const TimerDial({required this.timer, super.key});

  final CookTimer timer;

  static const double _dial = 128;

  /// three keys side by side
  static const double _keys = 160;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final isUp = timer.isUpAt(DateTime.now());
    final dial = RoundCounter(
      state: isUp
          ? CounterState.done
          : timer.isPaused
          ? CounterState.paused
          : CounterState.waiting,
      until: timer.until ?? DateTime.now(),
      held: timer.left,
      pause: timer.total,
      size: _dial,
      label: translate(timer.isPaused ? 'cook.paused' : 'cook.left'),
      format: clockText,
    );
    return LayoutBuilder(
      builder: (context, room) {
        final hasRoomBeside = room.maxWidth - MediaQuery.textScalerOf(context).scale(_dial) - Space.lg >= _keys;
        final words = _Words(timer: timer, isUp: isUp);
        return hasRoomBeside
            ? Row(
                spacing: Space.lg,
                children: [
                  dial,
                  Expanded(child: words),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.md,
                children: [
                  Center(child: dial),
                  words,
                ],
              );
      },
    );
  }
}

class _Words extends ConsumerWidget {
  const _Words({required this.timer, required this.isUp});

  final CookTimer timer;
  final bool isUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final keeper = ref.read(timersProvider.notifier);
    final name = timerName(timer, translate);
    final note = switch (timer) {
      _ when isUp && timer.more > Duration.zero => translate('cook.look', {'time': spell(timer.more, translate)}),
      _ when isUp => name,
      _ => timer.recipe?.title ?? '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Semantics(
          liveRegion: isUp,
          child: Text(isUp ? translate('cook.up') : name, style: look.strong),
        ),
        if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: look.palette.mutedForeground)),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            if (!isUp && timer.isPaused) _Key(glyph: Glyphs.play, label: translate('cook.resume'), onPressed: () => keeper.resume(timer.place)),
            if (!isUp && !timer.isPaused) _Key(glyph: Glyphs.pause, label: translate('cook.pause'), onPressed: () => keeper.pause(timer.place)),
            _Key(glyph: Glyphs.add, label: translate('cook.plus'), onPressed: () => keeper.addMinute(timer.place)),
            _Key(glyph: Glyphs.close, label: translate('cook.away'), onPressed: () => keeper.putAway(timer.place)),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.glyph, required this.label, required this.onPressed});

  final String glyph;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return Press(
      label: label,
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(color: palette.secondary, shape: BoxShape.circle),
        child: SizedBox.square(
          dimension: fingerOf(context),
          child: Center(child: Glyph(glyph, size: 19, color: palette.foreground)),
        ),
      ),
    );
  }
}
