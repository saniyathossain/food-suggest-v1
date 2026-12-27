import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/water.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/water.dart';

/// The glasses of today, or of the night while the plan follows a fast, and the last seven days under them.
class WaterPane extends ConsumerWidget {
  const WaterPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final glasses = ref.watch(glassesProvider);
    final keeper = ref.read(waterProvider.notifier);
    ref.listen(glassesProvider, (_, now) {
      if (now != null && now.isElsewhere) keeper.keep(now.counted(now.count));
    });
    if (glasses == null) return const SizedBox.shrink();
    final Glasses(:count, :isNight) = glasses;
    final hasPast = glasses.water.past.entries.any((day) => day.key != glasses.day && day.value > 0);
    return Pane(
      title: translate(isNight ? 'front.waterNight' : 'front.water'),
      glyph: Glyphs.water,
      lead: translate(isNight ? 'front.waterNightNote' : 'front.waterNote', {'n': count, 'goal': waterGoal}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          ExcludeSemantics(child: _Row(count: count)),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              if (count < waterGoal)
                WordKey(words: translate('front.addGlass'), glyph: Glyphs.add, kind: KeyKind.soft, onPressed: () => keeper.keep(glasses.counted(count + 1))),
              if (count > 0)
                WordKey(words: translate('front.takeBack'), glyph: Glyphs.minus, kind: KeyKind.soft, onPressed: () => keeper.keep(glasses.counted(count - 1))),
            ],
          ),
          if (hasPast) _Week(week: waterWeek(glasses.water, glasses.day)),
          Text(translate('front.waterLimit'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}

/// Eight glasses: the drunk ones hold water, the others wait as an outline.
class _Row extends StatelessWidget {
  const _Row({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var at = 0; at < waterGoal; at += 1)
        Expanded(
          child: Center(child: _Glass(isFull: at < count)),
        ),
    ],
  );
}

class _Glass extends StatelessWidget {
  const _Glass({required this.isFull});

  final bool isFull;

  static const double _size = 30;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final pace = paceOf(context, Pace.base);
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        children: [
          // the water stands up to the wave of the sign
          Positioned(
            left: _size * 0.24,
            right: _size * 0.24,
            top: _size * 0.36,
            bottom: _size * 0.14,
            child: AnimatedScale(
              scale: isFull ? 1 : 0,
              alignment: Alignment.bottomCenter,
              duration: pace,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.fruitWater,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                ),
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: isFull ? 1 : 0.35,
            duration: pace,
            child: Glyph(Glyphs.water, size: _size, color: palette.foreground),
          ),
        ],
      ),
    );
  }
}

/// A column a day, as high as its glasses; a short line where nobody counted: that is not a zero.
class _Week extends ConsumerWidget {
  const _Week({required this.week});

  final List<(String, int?)> week;

  static const double _high = 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final counted = [for (final (_, glasses) in week) ?glasses];
    return Semantics(
      label: '${translate('dash.waterWeek')}: ${translate('dash.waterSum', {'n': counted.fold(0, (sum, glasses) => sum + glasses), 'days': counted.length})}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Text(translate('dash.waterWeek'), style: look.small.copyWith(color: palette.mutedForeground)),
          SizedBox(
            height: _high,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (_, glasses) in week)
                  Expanded(
                    child: Center(
                      heightFactor: 1,
                      child: SizedBox(
                        width: 18,
                        height: glasses == null ? 1.5 : 6 + (_high - 6) * glasses / waterGoal,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: glasses == null ? palette.border : palette.fruitWater,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(Corner.sm), bottom: Radius.circular(2)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              for (final (index, (day, _)) in week.indexed)
                Expanded(
                  // every second one, or large words would not fit side by side
                  child: index.isEven
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(briefDay(translate, day), style: look.small.copyWith(color: palette.mutedForeground)),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
