import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/medicines/plate_sign.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/preferences.dart';

/// The hour's part of the day, told again only when it changes.
final partNowProvider = Provider.autoDispose<DayPart>((ref) => ref.watch(minuteProvider.select((now) => partAt(now.hour))));

(String, Color) _lightOf(DayPart part, Palette palette) => switch (part) {
  DayPart.morning => (Glyphs.sunrise, palette.fruitPapaya),
  DayPart.noon => (Glyphs.sun, palette.fruitMango),
  DayPart.evening => (Glyphs.sunset, palette.fruitWater),
  DayPart.night || DayPart.unknown => (Glyphs.moon, palette.toneIris),
};

/// A day with its medicines: morning, noon, evening and night, each beside a drop of its light. It tells what was written down, never whether it
/// was taken.
class DayParts extends ConsumerWidget {
  const DayParts({required this.day, super.key});

  final List<MedicineDayPartDto> day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(partNowProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (at, part) in day.indexed) ...[
          if (at > 0) const Hairline(indent: _drop + Space.md),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: _Part(part: part, isNow: part.partValue == now),
          ),
        ],
      ],
    );
  }
}

const double _drop = 34;

class _Part extends ConsumerWidget {
  const _Part({required this.part, required this.isNow});

  final MedicineDayPartDto part;
  final bool isNow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final MedicineDayPartDto(partValue: time, :medicines) = part;
    final (glyph, light) = _lightOf(time, palette);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: light.withValues(alpha: 0.24), shape: BoxShape.circle),
          child: SizedBox.square(
            dimension: _drop,
            child: Center(child: Glyph(glyph, size: 19, color: Color.lerp(light, palette.foreground, 0.45)!)),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.sm,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _drop),
                child: Wrap(
                  spacing: Space.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runAlignment: WrapAlignment.center,
                  children: [
                    Text(translate('meds.timeOptions.${time.wire}'), style: look.strong),
                    if (isNow) _Now(words: translate('library.now')),
                    if (medicines.isEmpty) Text(translate('library.nothing'), style: look.small.copyWith(color: palette.mutedForeground)),
                  ],
                ),
              ),
              for (final medicine in medicines) Taken(medicine),
            ],
          ),
        ),
      ],
    );
  }
}

class _Now extends StatelessWidget {
  const _Now({required this.words});

  final String words;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.primarySoft, borderRadius: BorderRadius.circular(Corner.full)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(words, style: look.small),
      ),
    );
  }
}

/// One medicine of the day: how it stands to the plate, its name, and the doctor's own words.
class Taken extends ConsumerWidget {
  const Taken(this.medicine, {super.key});

  /// from this size of text on the name needs the whole width, so that a long one is not broken in the middle
  static const _large = 1.6;

  final ProfileMedicineDto medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final words = [medicine.strength ?? '', medicine.doseText, timingWords(ref.watch(translateProvider), medicine.foodTiming)];
    final sign = PlateSign(medicine.foodTiming, width: 46);
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(medicine.name, style: look.body),
        Text(words.where((word) => word.isNotEmpty).join(' · '), style: look.small.copyWith(color: look.palette.mutedForeground)),
      ],
    );
    return MergeSemantics(
      child: MediaQuery.textScalerOf(context).scale(1) >= _large
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Space.xs, children: [sign, name])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.md,
              children: [
                Padding(padding: const EdgeInsets.only(top: 2), child: sign),
                Expanded(child: name),
              ],
            ),
    );
  }
}
