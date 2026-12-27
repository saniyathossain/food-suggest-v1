import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';

/// Every medicine of the library: searched by name or group, narrowed by group and by how it stands to food, in any order, a page at a time.
class LibraryPart extends ConsumerStatefulWidget {
  const LibraryPart({this.onPicked, this.taken = const {}, super.key});

  /// a medicine is chosen here instead of opened; those that are [taken] are left out
  final ValueChanged<String>? onPicked;
  final Set<String> taken;

  @override
  ConsumerState<LibraryPart> createState() => _LibraryPartState();
}

class _LibraryPartState extends ConsumerState<LibraryPart> {
  final _typed = TextEditingController();
  Timer? _pause;
  MedicineFilter _filter = everyMedicine;

  /// the groups and the ways to take it, with their counts, stay while another list comes
  MedicinePageDto? _last;

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _narrow({String? words, String? group, FoodTiming? Function()? timing, MedicineSort? sort}) => setState(
    () => _filter = (
      words: words ?? _filter.words,
      group: group ?? _filter.group,
      timing: timing == null ? _filter.timing : timing(),
      sort: sort ?? _filter.sort,
    ),
  );

  void _onTyped(String words) {
    _pause?.cancel();
    void search() => _narrow(words: words.trim());
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  void _reset() {
    _typed.clear();
    setState(() => _filter = everyMedicine);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final asked = medicineShelfProvider(_filter);
    final found = ref.watch(asked);
    final page = found.value;
    _last = page ?? _last;
    final medicines = page?.items.where((medicine) => !widget.taken.contains(medicine.slug)).toList();
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverList.list(
            children: [
              Field(
                controller: _typed,
                hint: translate('library.search'),
                glyph: Glyphs.search,
                clearLabel: translate('list.clearSearch'),
                onChanged: _onTyped,
              ),
              const SizedBox(height: Space.sm),
              if (_last case final last?) _Narrow(filter: _filter, page: last, onNarrowed: _narrow),
              if (page != null) Text(translate('list.results', {'n': page.total}), style: _quiet(context)),
              const SizedBox(height: Space.sm),
            ],
          ),
        ),
        if (page == null && found.isLoading)
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          )
        else if (page == null)
          SliverToBoxAdapter(
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else if (medicines!.isEmpty)
          SliverToBoxAdapter(
            child: Said(glyph: Glyphs.nothing, words: translate('library.emptyTitle'), action: translate('list.reset'), onAction: _reset),
          )
        else
          SliverList.separated(
            itemCount: medicines.length,
            separatorBuilder: (_, _) => const Hairline(indent: MedicineRow.indent),
            itemBuilder: (_, index) => MedicineRow(
              medicine: medicines[index],
              onPressed: switch (widget.onPicked) {
                null => null,
                final pick => () => pick(medicines[index].slug),
              },
            ),
          ),
        if (page != null && page.nextCursor != null)
          SliverPadding(
            padding: const EdgeInsets.all(Space.lg),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: WordKey(
                  words: translate('common.more', {'n': page.total - page.items.length}),
                  kind: KeyKind.soft,
                  onPressed: () => unawaited(ref.read(asked.notifier).more()),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static TextStyle _quiet(BuildContext context) => Look.of(context).small.copyWith(color: Look.of(context).palette.mutedForeground);

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = Space.md; top < size.height; top += 116) {
      yield bone(Space.lg, top, MedicineSign.side, MedicineSign.side, Corner.md);
      yield bone(MedicineRow.indent, top + 2, size.width * 0.38, 15, Corner.sm);
      yield bone(MedicineRow.indent, top + 27, size.width * 0.5, 11, Corner.sm);
      yield bone(MedicineRow.indent, top + 50, size.width * 0.32, 18, Corner.sm);
    }
  }
}

/// The group, how it stands to food, and the order, each with what is chosen.
class _Narrow extends ConsumerWidget {
  const _Narrow({required this.filter, required this.page, required this.onNarrowed});

  final MedicineFilter filter;
  final MedicinePageDto page;
  final void Function({String? words, String? group, FoodTiming? Function()? timing, MedicineSort? sort}) onNarrowed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final any = translate('recipes.any');
    return Column(
      children: [
        PickRow<String>(
          name: translate('library.groups'),
          options: {'': any, for (final group in page.groups) group.slug: '${group.name} (${group.count})'},
          chosen: filter.group,
          onChosen: (group) => onNarrowed(group: group),
        ),
        const Hairline(),
        PickRow<FoodTiming>(
          name: translate('library.when'),
          options: {
            FoodTiming.unknown: any,
            for (final timing in page.timings)
              if (timing.value != FoodTiming.unknown) timing.value: '${timingWords(translate, timing.value)} (${timing.count})',
          },
          chosen: filter.timing ?? FoodTiming.unknown,
          onChosen: (timing) => onNarrowed(timing: () => timing == FoodTiming.unknown ? null : timing),
        ),
        const Hairline(),
        PickRow<MedicineSort>(
          name: translate('list.sort'),
          options: {for (final sort in MedicineSort.values) sort: translate(sort.word)},
          chosen: filter.sort,
          onChosen: (sort) => onNarrowed(sort: sort),
        ),
        const SizedBox(height: Space.sm),
      ],
    );
  }
}
