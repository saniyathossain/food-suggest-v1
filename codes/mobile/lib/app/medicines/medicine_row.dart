import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/medicine_page.dart';
import 'package:pathya/app/medicines/plate_sign.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// as much of a medicine as its page needs to open with
typedef MedicineBrief = ({String slug, String name});

void openMedicine(BuildContext context, MedicineBrief medicine) => openPage(context, MedicinePage(medicine: medicine));

String timingWords(Translate translate, FoodTiming timing) => translate('meds.foodOptions.${timing == FoodTiming.unknown ? FoodTiming.any.wire : timing.wire}');

/// Medicines of one group share a colour, the same as on the web (components/medicine/MedicineCard.tsx).
Color medicineTone(Palette palette, String group) {
  final tones = [palette.toneSky, palette.toneTeal, palette.aubergine, palette.coral, palette.mango, palette.toneRose, palette.toneIris];
  return tones[group.codeUnits.fold(0, (sum, letter) => sum + letter) % tones.length];
}

/// The sign of a medicine: its picture when there is one, else a pill on a wash of its group's colour.
class MedicineSign extends StatelessWidget {
  const MedicineSign({required this.group, this.image, this.size = side, super.key});

  static const double side = 44;

  final String group;
  final String? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final tone = medicineTone(palette, group);
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: image != null
            ? Picture(path: image, group: 'functional', signSize: size * 0.45)
            : ColoredBox(
                color: tone.withValues(alpha: 0.16),
                child: Center(
                  child: Glyph(Glyphs.pill, size: size * 0.48, color: Color.lerp(tone, palette.foreground, 0.3)!),
                ),
              ),
      ),
    );
  }
}

/// How it stands to food: the drawing and its words.
class TimingLine extends ConsumerWidget {
  const TimingLine(this.timing, {super.key});

  final FoodTiming timing;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Space.sm,
    children: [
      PlateSign(timing, width: 44),
      Flexible(child: Text(timingWords(ref.watch(translateProvider), timing), style: Look.of(context).small)),
    ],
  );
}

/// A medicine of the library in a list: its sign, name and group, how it stands to food, and how many notes there are about it.
class MedicineRow extends ConsumerWidget {
  const MedicineRow({required this.medicine, this.onPressed, super.key});

  /// where the words of a row begin
  static const double indent = Space.lg + MedicineSign.side + Space.md;

  final MedicineCardDto medicine;

  /// opens its page by default
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final MedicineCardDto(:foodNotes, :drugConflicts) = medicine;
    final notes = [
      if (foodNotes > 0) translate('library.foodNotes', {'n': foodNotes}),
      if (drugConflicts > 0) translate('library.drugConflicts', {'n': drugConflicts}),
    ];
    return Press(
      ink: InkRoom.row,
      onPressed: onPressed ?? () => openMedicine(context, (slug: medicine.slug, name: medicine.name)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.md,
          children: [
            MedicineSign(group: medicine.groupSlug, image: medicine.image),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(medicine.name, style: look.strong),
                  Text(medicine.group, style: quiet),
                  TimingLine(medicine.foodTiming),
                  if (notes.isNotEmpty) Text(notes.join(' · '), style: quiet),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
