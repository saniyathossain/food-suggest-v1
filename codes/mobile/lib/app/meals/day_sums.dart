import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/meals/day_plate.dart';
import 'package:pathya/app/meter_rows.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/tokens.dart';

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
          DayPlate(log: log, foods: foods),
          MeterRows(meters: log.meters),
        ],
      ),
    );
  }
}
