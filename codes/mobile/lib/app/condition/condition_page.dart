import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition/condition_facts.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/plan/advice_part.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/verdict_foods.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/tab.dart';

/// Everything about one condition: what it is and when to see a doctor, what to eat and what not, the hours and the habits.
class ConditionPage extends ConsumerWidget {
  const ConditionPage({required this.condition, super.key});

  final ConditionSummaryDto condition;

  static const double _picture = 200;

  void _openFoods(BuildContext context, WidgetRef ref) {
    ref.read(foodFilterProvider.notifier).only(condition: condition.slug);
    ref.read(tabProvider.notifier).open(AppTab.foods);
    Navigator.of(context).popUntil((page) => page.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final asked = conditionProvider(condition.slug);
    final found = ref.watch(asked);
    final known = found.shown;
    return SubPage(
      screen: AppScreen.condition,
      title: known?.name ?? condition.name,
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.lg,
              children: [
                SizedBox(height: _picture, child: _hero(known)),
                Text(known?.summary ?? condition.summary, style: Look.of(context).body),
              ],
            ),
          ),
        ),
        if (known != null)
          ..._parts(context, ref, known)
        else if (found.hasError && !found.isLoading)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else
          SliverToBoxAdapter(
            child: SizedBox(
              height: 640,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
      ],
    );
  }

  Widget _hero(ConditionDetailDto? known) {
    final image = known?.image ?? condition.image;
    final pick = known?.pick;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.pane),
      child: Picture(key: ValueKey(image ?? pick?.cutout), path: image ?? pick?.cutout, group: pick?.category ?? '', isCutout: image == null, signSize: 56),
    );
  }

  List<Widget> _parts(BuildContext context, WidgetRef ref, ConditionDetailDto known) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final foods = known.foods;
    final lists = {
      for (final (verdict, list) in [
        (Verdict.recommended, foods.recommended),
        (Verdict.ok, foods.ok),
        (Verdict.limit, foods.limit),
        (Verdict.avoid, foods.avoid),
      ])
        if (list.isNotEmpty) verdict: list,
    };
    return [
      SliverToBoxAdapter(child: ConditionFacts(details: known.details)),
      if (lists.isNotEmpty)
        VerdictFoods(
          title: translate('condition.foods'),
          counts: lists.map((verdict, foods) => MapEntry(verdict, foods.length)),
          rowOf: (verdict, at) => _food(look, lists[verdict]![at]),
        ),
      SliverList.list(
        children: [
          if (lists.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
              child: WordKey(words: translate('dash.seeFoods'), glyph: Glyphs.search, kind: KeyKind.soft, onPressed: () => _openFoods(context, ref)),
            ),
          if (known.timing.isNotEmpty) TimingPane(title: translate('condition.timing'), items: known.timing, hasConditions: false),
          if (known.habits.isNotEmpty)
            Pane(
              title: translate('condition.habits'),
              glyph: Glyphs.footsteps,
              child: AdviceColumn(
                children: [
                  for (final habit in known.habits) Advice(glyph: Glyphs.health, color: look.palette.mutedForeground, title: habit.title, detail: habit.detail),
                ],
              ),
            ),
          if (known.sources.isNotEmpty)
            Pane(
              title: translate('sources.title'),
              glyph: Glyphs.source,
              child: SourceList(sources: known.sources),
            ),
          const Fineprint(),
        ],
      ),
    ];
  }

  static Widget _food(Look look, FoodItemDto food) => FoodLine(
    food: (slug: food.slug, name: food.name, image: food.image, cutout: food.cutout, group: food.category),
    children: [if (food.reason.isNotEmpty) Text(food.reason, style: look.small.copyWith(color: look.palette.mutedForeground))],
  );

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 360, Corner.pane);
    yield bone(Space.lg, 384, width * 0.3, 20, Corner.sm);
    yield bone(Space.lg, 418, width, 38, Corner.full);
    for (var top = 476.0; top < size.height; top += 72) {
      yield bone(Space.lg, top, FoodFacts.thumb, FoodFacts.thumb, Corner.md);
      yield bone(Space.lg + FoodFacts.thumb + Space.md, top + 6, width * 0.4, 15, Corner.sm);
      yield bone(Space.lg + FoodFacts.thumb + Space.md, top + 30, width * 0.6, 11, Corner.sm);
    }
  }
}
