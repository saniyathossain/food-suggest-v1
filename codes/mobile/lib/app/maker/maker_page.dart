import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/eat/eat_key.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/maker/add_part_page.dart';
import 'package:pathya/app/maker/dish_facts.dart';
import 'package:pathya/app/maker/dish_shelf.dart';
import 'package:pathya/app/maker/dish_sum.dart';
import 'package:pathya/app/maker/part_row.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/counter.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';

/// Make a recipe: ingredients from the catalogue with their weights, and what they come to for one serving. The dish itself is kept in
/// the account, or on this phone for a visitor.
class MakerPage extends ConsumerWidget {
  const MakerPage({super.key});

  Future<void> _askToRemove(BuildContext context, WidgetRef ref, Dish dish) async {
    final translate = ref.read(translateProvider);
    final keeper = ref.read(dishesProvider.notifier);
    final name = dish.name.trim().isEmpty ? translate('maker.unnamed') : dish.name.trim();
    final isSure = await askFirst(
      context,
      title: translate('maker.deleteAsk', {'name': name}),
      body: translate('maker.deleteBody'),
      yes: translate('maker.delete'),
      no: translate('ask.cancel'),
    );
    if (isSure) keeper.remove(then: ref.read(kitchenProvider).filled.where((one) => one.id != dish.id).firstOrNull);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final shelf = ref.watch(dishesProvider);
    final dish = shelf.open;
    final counted = ref.watch(dishFiguresProvider(dish.id));
    ref.listen(dishFiguresProvider(dish.id), (_, next) {
      final kcal = next.value?.each.kcal?.round();
      if (kcal != null && !next.isLoading) ref.read(dishesProvider.notifier).change((open) => open.id == dish.id ? open.changed(kcal: kcal) : open);
    });
    final figures = dish.parts.isEmpty ? null : counted.value;
    final kitchen = ref.watch(kitchenProvider);
    return SubPage(
      screen: AppScreen.maker,
      title: translate('maker.title'),
      note: translate('maker.lead'),
      slivers: [
        SliverList.list(
          children: [
            if (kitchen.hereOnly > 0 || kitchen.filled.any((one) => one.id != dish.id)) const DishShelfStrip(),
            if (counted.hasError && dish.parts.isNotEmpty)
              Failed(error: counted.error, isInPane: true, onRetry: () => ref.invalidate(dishFiguresProvider(dish.id))),
            DishSum(figures: figures),
            if (figures != null) EatKey(_eaten(translate, dish, figures), padding: underPane),
            // another dish has fields of its own
            _Naming(key: ValueKey(dish.id), dish: dish),
            _Parts(dish: dish),
            if (figures != null) DishFacts(figures: figures),
            if (dish.parts.isNotEmpty) _Method(key: ValueKey('method ${dish.id}'), dish: dish),
            if (!dish.isBlank)
              _Ends(isInAccount: dish.account != null, onNew: ref.read(dishesProvider.notifier).startNew, onRemove: () => _askToRemove(context, ref, dish)),
            const Fineprint(),
          ],
        ),
      ],
    );
  }
}

/// A new dish, or away with this one; and where it is kept.
class _Ends extends ConsumerWidget {
  const _Ends({required this.isInAccount, required this.onNew, required this.onRemove});

  final bool isInAccount;
  final VoidCallback onNew;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          WordKey(words: translate('maker.fresh'), glyph: Glyphs.add, kind: KeyKind.soft, onPressed: onNew),
          WordKey(words: translate('maker.delete'), glyph: Glyphs.remove, kind: KeyKind.grave, onPressed: onRemove),
          Text(translate(isInAccount ? 'maker.keptInAccount' : 'maker.kept'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}

/// The name of the dish and how many it feeds.
class _Naming extends ConsumerStatefulWidget {
  const _Naming({required this.dish, super.key});

  final Dish dish;

  @override
  ConsumerState<_Naming> createState() => _NamingState();
}

class _NamingState extends ConsumerState<_Naming> {
  late final _name = TextEditingController(text: widget.dish.name);

  /// it was changed on another device meanwhile
  @override
  void didUpdateWidget(_Naming old) {
    super.didUpdateWidget(old);
    if (widget.dish.name != old.dish.name && widget.dish.name != _name.text) _name.text = widget.dish.name;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final keeper = ref.read(dishesProvider.notifier);
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          Field(
            controller: _name,
            label: translate('maker.name'),
            hint: translate('maker.namePlaceholder'),
            action: TextInputAction.done,
            onChanged: (name) => keeper.change((dish) => dish.changed(name: name)),
          ),
          Ends(
            start: Text(translate('maker.servings'), style: Look.of(context).body),
            end: Counter(
              value: widget.dish.servings,
              most: mostServings,
              label: translate('maker.servings'),
              less: translate('kit.counter.less', {'0': translate('maker.servings')}),
              more: translate('kit.counter.more', {'0': translate('maker.servings')}),
              onChanged: (servings) => keeper.change((dish) => dish.changed(servings: servings)),
            ),
          ),
        ],
      ),
    );
  }
}

/// What is in the pot, and the key for the next thing.
class _Parts extends ConsumerWidget {
  const _Parts({required this.dish});

  final Dish dish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final keeper = ref.read(dishesProvider.notifier);
    final known = ref.watch(foodsBySlugProvider);
    final counted = {for (final part in ref.watch(dishFiguresProvider(dish.id)).value?.parts ?? const <DishPartDto>[]) part.food: part};
    return Pane(
      title: translate('maker.ingredients'),
      glyph: Glyphs.list,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dish.parts.isEmpty) Said(glyph: Glyphs.pot, words: translate('maker.empty')),
          for (final (at, part) in dish.parts.indexed) ...[
            if (at > 0) const Hairline(),
            PartRow(
              key: ValueKey(part.food),
              part: part,
              food: known[part.food],
              counted: counted[part.food],
              color: partColor(look.palette, at),
              onChanged: (next) => keeper.change((dish) => dish.having(next)),
              onRemoved: () {
                unawaited(HapticFeedback.selectionClick());
                keeper.change((dish) => dish.without(part.food));
              },
            ),
          ],
          const SizedBox(height: Space.sm),
          if (dish.isFull)
            Text(translate('maker.full', {'n': mostParts}), style: look.small.copyWith(color: look.palette.mutedForeground))
          else
            WordKey(words: translate('maker.add'), glyph: Glyphs.add, isWide: true, onPressed: () => openPage(context, const AddPartPage())),
        ],
      ),
    );
  }
}

/// How it is made, in the person's own words.
class _Method extends ConsumerStatefulWidget {
  const _Method({required this.dish, super.key});

  final Dish dish;

  @override
  ConsumerState<_Method> createState() => _MethodState();
}

class _MethodState extends ConsumerState<_Method> {
  late final _written = TextEditingController(text: widget.dish.method);

  @override
  void didUpdateWidget(_Method old) {
    super.didUpdateWidget(old);
    if (widget.dish.method != old.dish.method && widget.dish.method != _written.text) _written.text = widget.dish.method;
  }

  @override
  void dispose() {
    _written.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('maker.method'),
      glyph: Glyphs.edit,
      child: Field(
        controller: _written,
        hint: translate('maker.methodPlaceholder'),
        lines: 4,
        onChanged: (method) => ref.read(dishesProvider.notifier).change((dish) => dish.changed(method: method)),
      ),
    );
  }
}

Eaten _eaten(Translate translate, Dish dish, DishFiguresDto figures) =>
    Eaten(title: dish.name.trim().isEmpty ? translate('maker.unnamed') : dish.name.trim(), dish: dish.ask, kcal: figures.each.kcal);
