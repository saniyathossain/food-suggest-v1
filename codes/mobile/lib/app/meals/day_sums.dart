import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/meter_rows.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/charts/meter.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The day beside what a day may hold: energy first, then what to stay under and what to reach. The energy counts what waits on this phone too;
/// the others are the server's to work out.
class DaySums extends ConsumerWidget {
  const DaySums({required this.log, required this.foods, super.key});

  final DayLogDto log;
  final List<LoggedFood> foods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          EnergyOfDay(log: log, foods: foods),
          MeterRows(meters: log.meters),
        ],
      ),
    );
  }
}

/// "1,240 of 1,800 kcal" with its bar and what is left.
class EnergyOfDay extends ConsumerWidget {
  const EnergyOfDay({required this.log, required this.foods, super.key});

  final DayLogDto log;
  final List<LoggedFood> foods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final target = log.meters.where((meter) => meter.key == MeterKey.kcal).firstOrNull?.target ?? 0;
    final eaten = kcalOf(foods).round();
    final left = target.round() - eaten;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Text(translate('app.meals.ofDay', {'n': eaten, 'goal': target.round()}), style: look.title),
          if (target > 0) Meter(share: eaten / target, color: left < 0 ? look.palette.avoid : look.palette.mainKey, height: 12),
          Text(
            translate(left < 0 ? 'planner.over' : 'planner.left', {'n': left.abs()}),
            style: look.small.copyWith(color: left < 0 ? look.palette.avoidInk : look.palette.mutedForeground),
          ),
        ],
      ),
    );
  }
}
