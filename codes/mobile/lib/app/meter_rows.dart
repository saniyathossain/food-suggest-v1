import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/charts/meter.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What to stay under and what to reach, each with its bar. The energy is left out: it has a place of its own.
class MeterRows extends StatelessWidget {
  const MeterRows({required this.meters, super.key});

  final List<MeterDto> meters;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Space.md,
    children: [
      for (final meter in meters)
        if (meter.key != MeterKey.kcal && meter.key != MeterKey.unknown) _MeterRow(meter: meter),
    ],
  );
}

class _MeterRow extends ConsumerWidget {
  const _MeterRow({required this.meter});

  final MeterDto meter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final isBangla = look.language.isBangla;
    final isGoal = meter.kind == MeterKind.goal;
    final unit = translate('dash.units.${meter.unit}');
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.xs,
        children: [
          Ends(
            start: Text(translate('planner.meters.${meter.key.wire}'), style: look.small.copyWith(color: palette.foreground)),
            end: Text(
              '${digits(amount(meter.amount), isBangla: isBangla)} · ${translate(isGoal ? 'dash.aim' : 'dash.limit')} '
              '${digits(amount(meter.target), isBangla: isBangla)} $unit',
              style: look.small.copyWith(color: meter.over ? palette.avoidInk : palette.mutedForeground),
            ),
          ),
          Meter(
            share: meter.share.toDouble(),
            color: meter.over
                ? palette.avoid
                : isGoal
                ? palette.recommended
                : palette.limit,
            height: 6,
          ),
        ],
      ),
    );
  }
}
