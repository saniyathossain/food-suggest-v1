import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The time a dish takes as one band: the part at the board, then the part at the fire, each as long as its minutes.
class TimeBand extends ConsumerWidget {
  const TimeBand({required this.prep, required this.cook, super.key});

  final int prep;
  final int cook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final parts = [('recipes.prep', prep, palette.toneTeal), ('recipes.cook', cook, palette.coral)].where((part) => part.$2 > 0).toList();
    if (parts.isEmpty) return const SizedBox.shrink();
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: paceOf(context, const Duration(milliseconds: 700)),
            curve: Curves.easeOutCubic,
            builder: (context, drawn, band) => ClipRect(
              child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: drawn, child: band),
            ),
            child: Row(
              spacing: 3,
              children: [
                for (final (_, minutes, color) in parts)
                  Expanded(
                    flex: minutes,
                    child: SizedBox(
                      height: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Corner.full)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: Space.lg,
            runSpacing: Space.xs,
            children: [
              for (final (word, minutes, color) in parts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      child: const SizedBox.square(dimension: 9),
                    ),
                    Flexible(
                      child: Text(
                        '${translate(word)} ${digits('$minutes', isBangla: look.language.isBangla)} ${translate('recipes.minutes')}',
                        style: look.small,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
