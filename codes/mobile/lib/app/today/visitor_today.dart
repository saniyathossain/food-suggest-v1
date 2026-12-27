import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition_rows.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/spotlight/ways_in.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Today for somebody who has not signed in: the food of the day, the way to the search, what is in season, and the conditions.
class VisitorToday extends ConsumerWidget {
  const VisitorToday({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final start = ref.watch(startProvider);
    return PageFrame(
      title: translate('front.title'),
      onRefresh: () => ref.read(shelfProvider).afresh(() => Future.wait([ref.refresh(startProvider.future), ref.refresh(seasonProvider.future)])),
      slivers: switch (start) {
        AsyncValue(shown: null, isLoading: true) => [
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
        ],
        AsyncValue(shown: final BootstrapDto known) => [
          SliverToBoxAdapter(child: _Lead(pick: known.front.pick)),
          const SliverToBoxAdapter(child: _Season()),
          SliverToBoxAdapter(child: PartTitle(translate('front.conditions'), glyph: Glyphs.health)),
          ConditionRows(conditions: known.conditions),
        ],
        AsyncValue(:final error) => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: error, onRetry: () => ref.invalidate(startProvider)),
          ),
        ],
      },
    );
  }

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, _Lead.pictureHeight, Corner.pane);
    yield bone(Space.lg, _Lead.pictureHeight + 16, width * 0.4, 18, Corner.sm);
    yield bone(Space.lg, _Lead.pictureHeight + 44, width * 0.7, 12, Corner.sm);
    yield bone(Space.lg, _Lead.pictureHeight + 76, width, 48, Corner.full);
    for (var left = Space.lg; left < size.width; left += _Season.tile + Space.md) {
      yield bone(left, _Lead.pictureHeight + 212, _Season.tile, _Season.tile, Corner.lg);
    }
  }
}

/// The food of the day, large and cut out, and the search under it.
class _Lead extends ConsumerWidget {
  const _Lead({required this.pick});

  static const double pictureHeight = 220;

  final FrontPickDto? pick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final food = pick;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (food != null) ...[
            Press(
              onPressed: () => openFood(context, (slug: food.slug, name: food.name, image: null, cutout: food.cutout, group: '')),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: pictureHeight,
                    child: Picture(path: food.cutout, isCutout: true, signSize: 56),
                  ),
                  const SizedBox(height: Space.md),
                  Text(food.name, style: look.title),
                  SignedWords(
                    glyph: Glyphs.season,
                    words: translate(food.helps == 1 ? 'front.helpsOne' : 'front.helps', {'n': food.helps}),
                    color: look.palette.recommendedInk,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
          ],
          const SearchPill(),
        ],
      ),
    );
  }
}

/// What the market has this month. Nothing at all while it is unknown or empty: the page is whole without it.
class _Season extends ConsumerWidget {
  const _Season();

  static const double tile = 116;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(seasonProvider).shown ?? const <FoodSearchDto>[];
    if (foods.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PartTitle(ref.watch(translateProvider)('home.seasonTitle'), glyph: Glyphs.season),
        FoodRail(foods: [for (final food in foods) briefOf(food)], size: tile),
      ],
    );
  }
}
