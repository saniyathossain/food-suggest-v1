import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_row.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';
import 'package:pathya/state/shelf.dart';

/// Finds one food by its name: the field, and what the server knows for the words, each with its energy.
class FoodFinder extends ConsumerStatefulWidget {
  const FoodFinder({required this.hint, required this.isShown, required this.onChosen, super.key});

  final String hint;
  final bool Function(FoodSearchDto food) isShown;
  final ValueChanged<FoodSearchDto> onChosen;

  @override
  ConsumerState<FoodFinder> createState() => _FoodFinderState();
}

class _FoodFinderState extends ConsumerState<FoodFinder> {
  final _typed = TextEditingController();
  String _words = '';
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _onTyped(String words) {
    _pause?.cancel();
    void search() => setState(() => _words = words.trim());
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final asked = foundFoodsProvider(_words);
    final found = ref.watch(asked);
    final foods = found.shown?.where(widget.isShown).toList();
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
          sliver: SliverToBoxAdapter(
            child: Field(controller: _typed, hint: widget.hint, glyph: Glyphs.search, clearLabel: translate('list.clearSearch'), onChanged: _onTyped),
          ),
        ),
        if (foods == null && found.isLoading)
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          )
        else if (foods == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else if (foods.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.nothing, words: translate('planner.noFood')),
          )
        else
          SliverList.separated(
            itemCount: foods.length,
            separatorBuilder: (_, _) => const Hairline(indent: Space.lg + FoodFacts.thumb + Space.md),
            itemBuilder: (_, index) => _Found(food: foods[index], onPressed: () => widget.onChosen(foods[index])),
          ),
      ],
    );
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 10.0; top < size.height; top += 73) {
      yield bone(Space.lg, top, FoodFacts.thumb, FoodFacts.thumb, Corner.md);
      yield bone(wordsStart, top + 8, size.width * 0.4, 14, Corner.sm);
      yield bone(wordsStart, top + 31, size.width * 0.3, 11, Corner.sm);
    }
  }
}

class _Found extends ConsumerWidget {
  const _Found({required this.food, required this.onPressed});

  final FoodSearchDto food;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Press(
      ink: InkRoom.row,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        child: FoodFacts(
          food: briefOf(food),
          children: [
            Text(switch (food.macros) {
              final macros? => '${digits('${macros.kcal.round()}', isBangla: look.language.isBangla)} ${translate('foods.kcalPer')}',
              null => translate('maker.noFigure'),
            }, style: look.small.copyWith(color: look.palette.mutedForeground)),
          ],
        ),
      ),
    );
  }
}
