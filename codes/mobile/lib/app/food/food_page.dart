import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/food/glycemic_pane.dart';
import 'package:pathya/app/food/nutrition_pane.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Everything about one food. Its name and picture stand at once, for the list it was opened from knew them.
class FoodPage extends ConsumerStatefulWidget {
  const FoodPage({required this.food, super.key});

  final FoodBrief food;

  @override
  ConsumerState<FoodPage> createState() => _FoodPageState();
}

class _FoodPageState extends ConsumerState<FoodPage> {
  /// the way of cooking looked at; the picture and the figures follow it
  String _way = '';

  static const double _picture = 240;

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final asked = foodProvider(widget.food.slug);
    final found = ref.watch(asked);
    final food = found.shown;
    final way = food?.variants.where((variant) => variant.slug == _way).firstOrNull ?? food?.variants.where((variant) => variant.isDefault).firstOrNull;
    return SubPage(
      screen: AppScreen.food,
      title: food?.name ?? widget.food.name,
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
            child: SizedBox(height: _picture, child: _hero(food, way)),
          ),
        ),
        if (food != null)
          SliverList.list(children: _parts(food, way))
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

  Widget _hero(FoodDetailDto? food, FoodVariantDto? way) {
    final cooked = _way.isEmpty ? null : way?.photo;
    final cutout = cooked == null ? food?.cutout ?? widget.food.cutout : (cooked.transparent ? cooked.url : null);
    final image = cooked?.url ?? food?.image ?? widget.food.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.pane),
      child: Picture(key: ValueKey(cutout ?? image), path: cutout ?? image, group: widget.food.group, isCutout: cutout != null, signSize: 72),
    );
  }

  List<Widget> _parts(FoodDetailDto food, FoodVariantDto? way) {
    final translate = ref.watch(translateProvider);
    final glycemic = way?.glycemic ?? (way == null || way.isDefault ? food.glycemic : null);
    final good = food.pairs.where((pair) => pair.relation == PairKind.pairsWell || pair.relation == PairKind.boostsAbsorption).toList();
    final bad = food.pairs.where((pair) => pair.relation == PairKind.avoidTogether || pair.relation == PairKind.keepApart).toList();
    return [
      _Facts(food: food),
      if (food.verdicts.isNotEmpty)
        Pane(
          title: translate('food.byCondition'),
          glyph: Glyphs.doctor,
          child: _Verdicts(verdicts: food.verdicts),
        ),
      if (way != null) NutritionPane(food: food, way: way, onWay: (slug) => setState(() => _way = slug)),
      if (glycemic != null) GlycemicPane(glycemic: glycemic),
      if (good.isNotEmpty)
        Pane(
          title: translate('pairs.goodTitle'),
          glyph: Glyphs.good,
          child: _Pairs(pairs: good),
        ),
      if (bad.isNotEmpty)
        Pane(
          title: translate('pairs.cautionTitle'),
          glyph: Glyphs.warning,
          child: _Pairs(pairs: bad),
        ),
      if (food.swaps.isNotEmpty) ...[
        PartTitle(translate('food.swaps'), glyph: Glyphs.swap),
        FoodRail(foods: [for (final swap in food.swaps) (slug: swap.slug, name: swap.name, image: swap.image, cutout: swap.cutout, group: food.category.slug)]),
        const SizedBox(height: Space.xl),
      ],
      if (food.sources.isNotEmpty)
        Pane(
          title: translate('sources.title'),
          glyph: Glyphs.source,
          child: SourceList(sources: food.sources),
        ),
      const Fineprint(),
    ];
  }

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width * 0.4, 14, Corner.sm);
    yield bone(Space.lg, 26, width * 0.6, 14, Corner.sm);
    yield bone(Space.lg, 60, width, 260, Corner.pane);
    yield bone(Space.lg, 332, width, 300, Corner.pane);
  }
}

/// Its group, when the market has it, and at which meals it stands.
class _Facts extends ConsumerWidget {
  const _Facts({required this.food});

  final FoodDetailDto food;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Look.of(context).palette;
    final translate = ref.watch(translateProvider);
    final months = [for (final month in food.season) shortMonth(translate, month.toInt())].join(', ');
    final season = months.isEmpty || food.season.length == 12 ? translate('food.yearRound') : months;
    final meals = {for (final slot in food.mealSlots) slot.name}.join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          SignedWords(
            glyph: groupGlyphs[food.category.slug] ?? groupGlyphs['']!,
            words: [food.category.name, if (food.origin == FoodOrigin.imported) translate('food.imported')].join(' · '),
          ),
          SignedWords(
            glyph: Glyphs.season,
            words: food.inSeason && food.season.length < 12 ? '${translate('food.inSeason')} · $season' : '${translate('food.season')}: $season',
            color: food.inSeason ? palette.recommendedInk : null,
          ),
          if (meals.isNotEmpty) SignedWords(glyph: Glyphs.clock, words: '${translate('food.inMeals')}: $meals'),
        ],
      ),
    );
  }
}

/// What each condition says of it and why, the strictest first.
class _Verdicts extends ConsumerWidget {
  const _Verdicts({required this.verdicts});

  final List<FoodConditionVerdictDto> verdicts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final sorted = [...verdicts]..sort((one, other) => one.verdict.index.compareTo(other.verdict.index));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (at, said) in sorted.indexed) ...[
          if (at > 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Space.md),
              child: Hairline(),
            ),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                VerdictChip(verdict: said.verdict, words: '${said.condition.name} · ${translate('verdict.${said.verdict.wire}')}'),
                if (said.reason.isNotEmpty) Text(said.reason, style: look.body),
                SourceLine(said.source),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Pairs extends ConsumerWidget {
  const _Pairs({required this.pairs});

  final List<FoodPairDto> pairs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Column(
      children: [
        for (final pair in pairs)
          FoodLine(
            food: (
              slug: pair.withValue.slug,
              name: pair.withValue.name,
              image: pair.withValue.image,
              cutout: pair.withValue.cutout,
              group: pair.withValue.category,
            ),
            children: [
              Text(translate('pairs.kinds.${pair.relation.wire}'), style: look.small.copyWith(color: look.palette.mutedForeground)),
              Text(pair.reason, style: look.small),
              SourceLine(pair.source),
            ],
          ),
      ],
    );
  }
}
