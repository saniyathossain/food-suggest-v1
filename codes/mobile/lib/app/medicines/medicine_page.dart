import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/medicines/findings.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/medicines/plate_sign.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// One medicine of the library: how the label says to take it, the foods and medicines that matter with it, its brands, and the ways to write it
/// down or to check it with others. Never a dose.
class MedicinePage extends ConsumerWidget {
  const MedicinePage({required this.medicine, super.key});

  final MedicineBrief medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final asked = medicineProvider(medicine.slug);
    final found = ref.watch(asked);
    final known = found.shown;
    return SubPage(
      screen: AppScreen.medicine,
      title: known?.generic.name ?? medicine.name,
      note: known?.generic.group ?? '',
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        if (known != null)
          SliverList.list(children: _panes(known, translate))
        else if (found.isLoading)
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          )
        else
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          ),
      ],
    );
  }

  static List<Widget> _panes(MedicineDetailDto known, Translate translate) => [
    _How(known: known),
    Pane(
      title: translate('library.foodTitle'),
      glyph: Glyphs.foods,
      child: known.foods.isEmpty ? _Quiet(translate('library.noFood')) : Findings(foods: known.foods, isNamed: false, hasTitles: false),
    ),
    Pane(
      title: translate('library.drugTitle'),
      glyph: Glyphs.pill,
      child: known.drugs.isEmpty ? _Quiet(translate('library.noDrugs')) : Findings(drugs: known.drugs, hasTitles: false),
    ),
    if (known.brands.isNotEmpty)
      Pane(
        title: translate('library.brands'),
        glyph: Glyphs.list,
        child: _Brands(brands: known.brands),
      ),
    if (known.related.isNotEmpty) ...[
      PartTitle(translate('library.related'), glyph: Glyphs.pill),
      for (final (at, one) in known.related.indexed) ...[if (at > 0) const Hairline(indent: MedicineRow.indent), MedicineRow(medicine: one)],
    ],
    const Fineprint(),
  ];

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 210, Corner.pane);
    yield bone(Space.lg, 222, width, 260, Corner.pane);
    yield bone(Space.lg, 494, width, 260, Corner.pane);
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Text(words, style: look.body.copyWith(color: look.palette.mutedForeground));
  }
}

/// How the label says to take it, drawn and told, with the two things to do with it.
class _How extends ConsumerWidget {
  const _How({required this.known});

  final MedicineDetailDto known;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final generic = known.generic;
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          Row(
            spacing: Space.lg,
            children: [
              MedicineSign(group: known.groupSlug, image: known.image, size: 64),
              PlateSign(generic.foodTiming, width: 92),
            ],
          ),
          Semantics(header: true, child: Text(timingWords(translate, generic.foodTiming), style: look.title)),
          Text(generic.howToTake.isEmpty ? translate('library.noLabel') : generic.howToTake, style: look.body),
          SourceLine(generic.source),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              WordKey(
                words: translate('library.addToProfile'),
                glyph: Glyphs.add,
                onPressed: () => openPage(context, MedicinesPage(start: MedicinePlace.mine, preset: generic)),
              ),
              WordKey(
                words: translate('library.checkThis'),
                glyph: Glyphs.check,
                kind: KeyKind.soft,
                onPressed: () {
                  ref.read(pickedMedicinesProvider.notifier).add([generic.slug]);
                  openPage(context, const MedicinesPage(start: MedicinePlace.check));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Brands extends StatelessWidget {
  const _Brands({required this.brands});

  final List<BrandDto> brands;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (at, brand) in brands.indexed) ...[
          if (at > 0) const Hairline(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Ends(
              start: Text([brand.brand, brand.strength].where((words) => words.isNotEmpty).join(' · '), style: look.body),
              end: Text(brand.company, style: look.small.copyWith(color: look.palette.mutedForeground)),
            ),
          ),
        ],
      ],
    );
  }
}
