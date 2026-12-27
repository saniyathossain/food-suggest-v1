import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// The last seven days as bars of what was eaten, beside the line of a usual day. A press on one opens that day.
class WeekRail extends ConsumerWidget {
  const WeekRail({required this.person, required this.shift, required this.onShifted, super.key});

  final int person;

  /// the day that is open: 0 is today, -1 yesterday
  final int shift;
  final ValueChanged<int> onShifted;

  static const int _days = 7;
  static const double _high = 64;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final today = ref.watch(todayProvider);
    final range = ref.watch(weeksProvider(person)).shown;
    final target = range?.references.where((one) => one.key == MeterKey.kcal).firstOrNull?.target ?? 2000;
    final eaten = {for (final day in range?.days ?? const <DaySummaryDto>[]) day.date: day.totals.kcal ?? 0};
    // a day of feasting stays inside the picture
    final most = [target * 1.25, ...eaten.values].reduce((one, other) => one > other ? one : other);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
      child: Stack(
        children: [
          Positioned(
            left: Space.xs,
            right: Space.xs,
            top: Space.sm + _high * (1 - target / most),
            child: SizedBox(height: 1, child: ColoredBox(color: palette.border)),
          ),
          Row(
            children: [
              for (var back = 1 - _days; back <= 0; back += 1)
                Expanded(
                  child: _Day(
                    day: shifted(today, back),
                    share: (eaten[shifted(today, back)] ?? 0) / most,
                    label:
                        '${fullDay(translate, shifted(today, back))}, ${digits('${(eaten[shifted(today, back)] ?? 0).round()}', isBangla: look.language.isBangla)} ${translate('food.kcal')}',
                    isOpen: back == shift,
                    high: _high,
                    onPressed: () => onShifted(back),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.share, required this.label, required this.isOpen, required this.high, required this.onPressed});

  final String day;
  final double share;
  final String label;
  final bool isOpen;
  final double high;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Press(
      label: label,
      isSelected: isOpen,
      onPressed: onPressed,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: paceOf(context, Pace.base),
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          decoration: BoxDecoration(color: isOpen ? palette.secondary : palette.secondary.withValues(alpha: 0), borderRadius: BorderRadius.circular(Corner.lg)),
          child: Column(
            spacing: 6,
            children: [
              SizedBox(
                height: high,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: share),
                  duration: paceOf(context, const Duration(milliseconds: 700)),
                  curve: Curves.easeOutCubic,
                  builder: (context, shown, _) => Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: 14,
                      height: share == 0 ? 3 : 6 + (high - 6) * shown,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: share == 0 ? palette.track : (isOpen ? palette.primary : palette.coral.withValues(alpha: 0.55)),
                          borderRadius: BorderRadius.circular(Corner.full),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  digits('${dateOf(day).day}', isBangla: look.language.isBangla),
                  style: isOpen ? look.strong : look.small.copyWith(color: palette.mutedForeground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
