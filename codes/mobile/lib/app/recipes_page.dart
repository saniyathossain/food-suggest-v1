import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/way_row.dart';
import 'package:pathya/domain/recipes.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every recipe, narrowed by words, by kind, or to what suits the reader's own conditions. All of it happens on the phone.
class RecipesPage extends ConsumerStatefulWidget {
  const RecipesPage({super.key});

  @override
  ConsumerState<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends ConsumerState<RecipesPage> {
  final _typed = TextEditingController();
  RecipeFilter _filter = allRecipes;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _narrow({String? words, RecipeKind? Function()? kind, bool? isForMe, RecipeSort? sort}) => setState(
    () =>
        _filter = (words: words ?? _filter.words, kind: kind == null ? _filter.kind : kind(), isForMe: isForMe ?? _filter.isForMe, sort: sort ?? _filter.sort),
  );

  void _reset() {
    _typed.clear();
    _narrow(words: '', kind: () => null, isForMe: false);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final found = ref.watch(recipesProvider);
    final mine = ref.watch(myConditionsProvider);
    final all = found.shown;
    // whoever signs out takes their conditions along
    final filter = mine.isEmpty ? (words: _filter.words, kind: _filter.kind, isForMe: false, sort: _filter.sort) : _filter;
    final shown = all == null ? null : narrowedRecipes(all, filter, mine);
    return PageFrame(
      title: translate('recipes.title'),
      note: shown == null ? '' : translate('recipes.count', {'n': shown.length}),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(recipesProvider.future)),
      slivers: [
        if (all != null) SliverToBoxAdapter(child: _controls(filter, hasMine: mine.isNotEmpty)),
        switch (shown) {
          null when found.isLoading => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _cards, label: translate('common.loading')),
            ),
          ),
          null => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(recipesProvider)),
          ),
          [] => SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.nothing, words: translate('recipes.none'), action: translate('list.reset'), onAction: _reset),
          ),
          _ => SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.xl),
              itemBuilder: (_, index) => RecipeCard(recipe: shown[index]),
            ),
          ),
        },
      ],
    );
  }

  Widget _controls(RecipeFilter filter, {required bool hasMine}) {
    final translate = ref.watch(translateProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Field(
            controller: _typed,
            hint: translate('recipes.search'),
            glyph: Glyphs.search,
            clearLabel: translate('list.clearSearch'),
            onChanged: (words) => _narrow(words: words),
          ),
        ),
        const SizedBox(height: Space.md),
        _Maker(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WayRow(glyph: Glyphs.idea, name: translate('idea.open'), note: translate('idea.openLead'), onPressed: () => openPage(context, const IdeaPage())),
              const Hairline(),
              WayRow(
                glyph: Glyphs.pot,
                name: translate('maker.open'),
                note: translate('maker.openLead'),
                onPressed: () => openPage(context, const MakerPage()),
              ),
            ],
          ),
        ),
        Strip(
          children: [
            if (hasMine)
              StripPick(
                glyph: Glyphs.health,
                words: translate('recipes.forMe'),
                isOn: filter.isForMe,
                onPressed: () => _narrow(isForMe: !filter.isForMe),
              ),
            for (final kind in recipeKinds)
              StripPick(
                glyph: kindGlyphs[kind.wire],
                words: translate('recipes.kinds.${kind.wire}'),
                isOn: filter.kind == kind,
                onPressed: () => _narrow(kind: () => filter.kind == kind ? null : kind),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
          child: PickRow(
            name: translate('list.sort'),
            options: {for (final sort in RecipeSort.values) sort: translate('list.sorts.${sort.name}')},
            chosen: filter.sort,
            onChosen: (sort) => _narrow(sort: sort),
          ),
        ),
      ],
    );
  }

  static Iterable<RRect> _cards(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 46, Corner.full);
    for (var at = 0; at < 4; at += 1) {
      yield bone(Space.lg + at * 92, 58, 84, 34, Corner.full);
    }
    for (var top = 152.0; top < size.height; top += width / dishShape + 110) {
      yield bone(Space.lg, top, width, width / dishShape, Corner.pane);
      yield bone(Space.lg, top + width / dishShape + 14, width * 0.6, 18, Corner.sm);
      yield bone(Space.lg, top + width / dishShape + 44, width * 0.45, 12, Corner.sm);
    }
  }
}

/// The way to a recipe of one's own, on a low pane under the search.
class _Maker extends StatelessWidget {
  const _Maker({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.lg),
    child: DecoratedBox(
      decoration: BoxDecoration(color: Look.of(context).palette.pane, borderRadius: BorderRadius.circular(Corner.pane)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
        child: child,
      ),
    ),
  );
}
