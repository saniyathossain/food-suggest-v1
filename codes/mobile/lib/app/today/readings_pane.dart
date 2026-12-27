import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/charts/trend.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// A person's own readings over time, the ones taken last first. The app draws them and says how much they changed; it does not judge them here.
class ReadingsPane extends ConsumerWidget {
  const ReadingsPane({required this.person, super.key});

  final num person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final people = ref.watch(peopleProvider).shown;
    if (people == null) return const SizedBox.shrink();
    final measures = measuresOf(people.where((one) => one.id == person).firstOrNull?.labs ?? const []);
    return Pane(
      title: translate('dash.readings'),
      glyph: Glyphs.health,
      child: measures.isEmpty
          ? Text(translate('dash.noReadings'), style: Look.of(context).small)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xl,
              children: [for (final measure in measures) _Reading(measure: measure)],
            ),
    );
  }
}

class _Reading extends ConsumerWidget {
  const _Reading({required this.measure});

  final Measure measure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final (:days, :kinds, :rows) = measure;
    String write(num value) => digits(brief(value), isBangla: look.language.isBangla);
    String signed(num change) =>
        '${change > 0
            ? '+'
            : change < 0
            ? '−'
            : '±'}${write(change.abs())}';
    final isPressure = kinds.length > 1;
    final name = translate(isPressure ? 'bp.title' : 'labs.kinds.${kinds.first.wire}');
    final changes = rows.map((row) => signed(row.last.value - row.first.value)).join(' / ');
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    final hues = [palette.chart1, palette.chart4];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: look.strong),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${rows.map((row) => write(row.last.value)).join('/')} ', style: look.title),
                    TextSpan(text: rows.first.first.unit, style: quiet),
                  ],
                ),
              ),
              Text(
                days.length > 1 ? translate('dash.changed', {'n': changes, 'day': briefDay(translate, days.first)}) : briefDay(translate, days.first),
                style: quiet,
              ),
            ],
          ),
        ),
        if (days.length > 1)
          Trend(
            lines: [
              for (final (at, row) in rows.indexed) (label: isPressure ? translate('dash.pressure.$at') : name, color: hues[at], values: valuesOn(days, row)),
            ],
            names: [for (final day in days) briefDay(translate, day)],
            write: write,
            label: name,
            height: 72,
          ),
      ],
    );
  }
}
