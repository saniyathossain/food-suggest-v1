import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_row.dart';
import 'package:pathya/app/group_strip.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every food, narrowed by words, by group, or by one condition.
class FoodsPage extends ConsumerStatefulWidget {
  const FoodsPage({super.key});

  @override
  ConsumerState<FoodsPage> createState() => _FoodsPageState();
}

class _FoodsPageState extends ConsumerState<FoodsPage> {
  late final _typed = TextEditingController(text: ref.read(foodFilterProvider).words);
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  /// asks the server once the fingers rest, and at once when the field is emptied
  void _onTyped(String words) {
    _pause?.cancel();
    void search() => ref.read(foodFilterProvider.notifier).search(words);
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  void _reset() {
    _typed.clear();
    ref.read(foodFilterProvider.notifier).only();
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final filter = ref.watch(foodFilterProvider);
    ref.listen(foodFilterProvider.select((filter) => filter.words), (_, words) {
      if (words.isEmpty && _typed.text.isNotEmpty) _typed.clear();
    });
    final asked = foodsProvider((words: filter.words, group: filter.group));
    final found = ref.watch(asked);
    final foods = _narrowed(found.shown, filter.condition);
    return PageFrame(
      title: translate('nav.foods'),
      note: foods == null ? '' : translate('foods.results', [foods.length]),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: Field(
              controller: _typed,
              hint: translate('foods.placeholder'),
              glyph: Glyphs.search,
              clearLabel: translate('list.clearSearch'),
              onChanged: _onTyped,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: GroupStrip()),
        switch (found) {
          AsyncValue(shown: null, isLoading: true) => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          ),
          AsyncValue(shown: null, hasError: true, :final error) => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: error, onRetry: () => ref.invalidate(asked)),
          ),
          _ when foods == null || foods.isEmpty => SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.nothing, words: translate('foods.none'), action: translate('foods.reset'), onAction: filter.isOn ? _reset : null),
          ),
          _ => SliverList.separated(
            itemCount: foods.length,
            separatorBuilder: (_, _) => const Hairline(indent: wordsStart),
            itemBuilder: (_, index) => FoodRow(food: foods[index], condition: filter.condition),
          ),
        },
      ],
    );
  }

  /// with a condition: the foods it has a word on, the advised ones first
  static List<FoodSearchDto>? _narrowed(List<FoodSearchDto>? foods, String condition) {
    if (foods == null || condition.isEmpty) return foods;
    final said = [
      for (final food in foods)
        for (final verdict in food.verdicts)
          if (verdict.condition == condition) (food, verdict.verdict),
    ]..sort((one, other) => other.$2.index.compareTo(one.$2.index));
    return [for (final (food, _) in said) food];
  }

  /// the shape of the list: a picture and three lines for every row
  static Iterable<RRect> _rows(Size size) sync* {
    final room = size.width - wordsStart - Space.lg;
    for (var top = 14.0; top < size.height; top += 112) {
      yield bone(Space.lg, top, thumbSize, thumbSize, Corner.lg);
      yield bone(wordsStart, top + 4, room * 0.5, 15, Corner.sm);
      yield bone(wordsStart, top + 28, room * 0.7, 11, Corner.sm);
      yield bone(wordsStart, top + 54, room * 0.55, 24, Corner.full);
    }
  }
}
