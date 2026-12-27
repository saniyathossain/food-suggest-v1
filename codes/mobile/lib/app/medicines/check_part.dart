import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/findings.dart';
import 'package:pathya/app/medicines/link_map.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/medicines/pick_medicine_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';

/// "Do these go together?": pick two or more medicines and see what is recorded between them and with food. It never says "safe": nothing
/// recorded is not the same.
class CheckPart extends ConsumerStatefulWidget {
  const CheckPart({super.key});

  @override
  ConsumerState<CheckPart> createState() => _CheckPartState();
}

class _CheckPartState extends ConsumerState<CheckPart> {
  /// the last answer stays on show while the next one comes
  MedicineCheckDto? _last;

  @override
  Widget build(BuildContext context) {
    final picked = ref.watch(pickedMedicinesProvider);
    final asked = picked.isEmpty ? null : togetherProvider(picked.join(','));
    final found = asked == null ? null : ref.watch(asked);
    final check = picked.isEmpty ? null : _last = found?.value ?? _last;
    return SliverList.list(
      children: [
        _Picked(picked: picked, known: {for (final medicine in check?.medicines ?? const <MedicineCardDto>[]) medicine.slug: medicine}),
        if (asked != null && found!.hasError && !found.isLoading)
          Failed(error: found.error, isInPane: true, onRetry: () => ref.invalidate(asked))
        else if (check != null)
          _Answer(check: check)
        else if (asked != null)
          SizedBox(
            height: 260,
            child: Bones(
              shapes: (size) => [bone(Space.lg, 0, size.width - Space.lg * 2, 240, Corner.pane)],
              label: ref.watch(translateProvider)('common.loading'),
            ),
          ),
      ],
    );
  }
}

class _Picked extends ConsumerWidget {
  const _Picked({required this.picked, required this.known});

  final List<String> picked;
  final Map<String, MedicineCardDto> known;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final keeper = ref.read(pickedMedicinesProvider.notifier);
    final mine = ref.watch(myGenericsProvider);
    final isFull = picked.length >= mostTogether;
    return Pane(
      title: translate('library.checkTitle'),
      glyph: Glyphs.check,
      lead: translate('library.checkLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          if (picked.isNotEmpty)
            Column(
              children: [
                for (final (at, slug) in picked.indexed) ...[
                  if (at > 0) const Hairline(indent: MedicineSign.side + Space.md),
                  _Pick(slug: slug, medicine: known[slug], onTaken: () => keeper.take(slug)),
                ],
              ],
            ),
          if (isFull) Text(translate('library.checkMost'), style: look.small.copyWith(color: look.palette.mutedForeground)),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              if (!isFull)
                WordKey(
                  words: translate('library.checkAdd'),
                  glyph: Glyphs.add,
                  onPressed: () => openPage(context, PickMedicinePage(taken: picked.toSet(), onPicked: (slug) => keeper.add([slug]))),
                ),
              if (!isFull && mine.any((slug) => !picked.contains(slug)))
                WordKey(words: translate('library.checkMine'), glyph: Glyphs.pill, kind: KeyKind.soft, onPressed: () => keeper.add(mine)),
              if (picked.isNotEmpty) WordKey(words: translate('library.checkClear'), glyph: Glyphs.retry, kind: KeyKind.soft, onPressed: keeper.clear),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pick extends ConsumerWidget {
  const _Pick({required this.slug, required this.medicine, required this.onTaken});

  final String slug;
  final MedicineCardDto? medicine;
  final VoidCallback onTaken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final name = medicine?.name ?? slug;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: Space.md,
        children: [
          MedicineSign(group: medicine?.groupSlug ?? slug, image: medicine?.image),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: look.strong),
                if (medicine != null) Text(medicine!.group, style: look.small.copyWith(color: look.palette.mutedForeground)),
              ],
            ),
          ),
          Press(
            label: ref.watch(translateProvider)('library.take', {'name': name}),
            onPressed: onTaken,
            child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.close, size: 20, color: look.palette.mutedForeground)),
          ),
        ],
      ),
    );
  }
}

class _Answer extends ConsumerWidget {
  const _Answer({required this.check});

  final MedicineCheckDto check;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final MedicineCheckDto(:medicines, report: MedicationReportDto(:drugs, :foods)) = check;
    final hasFound = drugs.isNotEmpty;
    final said = medicines.length < 2
        ? translate('library.checkOne')
        : hasFound
        ? translate('library.checkFound', {'n': drugs.length})
        : translate('library.checkNone');
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          LinkMap(medicines: medicines, drugs: drugs, label: translate('library.graph')),
          Semantics(header: true, liveRegion: true, child: Text(said, style: look.title)),
          SignedWords(glyph: Glyphs.info, words: translate(hasFound || medicines.length < 2 ? 'meds.checksLead' : 'library.checkNoneLead')),
          if (hasFound || foods.isNotEmpty) Findings(drugs: drugs, foods: foods),
        ],
      ),
    );
  }
}
