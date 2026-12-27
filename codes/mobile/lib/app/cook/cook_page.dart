import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_bars.dart';
import 'package:pathya/app/cook/cook_step.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/awake.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/timers.dart';

/// [eaten] is what the meal log is told of the dish; without it, a recipe of ours that was weighed is told by its name.
void openCook(BuildContext context, RecipeDto recipe, {Eaten? eaten}) =>
    openPage(context, CookPage(recipe: recipe, eaten: eaten ?? (recipe.figures == null ? null : Eaten.recipe(recipe))));

/// Cook mode: one step at a time in type that is read from an arm's length, with the times that step names as keys, and the screen kept on. A swipe
/// or the keys at the lower edge turn the steps.
class CookPage extends ConsumerStatefulWidget {
  const CookPage({required this.recipe, this.eaten, super.key});

  final RecipeDto recipe;

  /// null when nothing could be counted
  final Eaten? eaten;

  @override
  ConsumerState<CookPage> createState() => _CookPageState();
}

class _CookPageState extends ConsumerState<CookPage> {
  late final _where = cookingProvider(widget.recipe.slug);
  late final _pages = PageController(initialPage: ref.read(_where).step);
  late final Awake _awake = ref.read(awakeProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_awake.keep(isOn: true));
    ref.read(counterProvider).noteScreen(AppScreen.cook);
  }

  @override
  void dispose() {
    unawaited(_awake.keep(isOn: false));
    _pages.dispose();
    super.dispose();
  }

  void _turnTo(int step) {
    final pace = paceOf(context, Pace.page);
    pace == Duration.zero ? _pages.jumpToPage(step) : unawaited(_pages.animateToPage(step, duration: pace, curve: Curves.easeOutCubic));
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final count = recipe.steps.length;
    final step = ref.watch(_where).step.clamp(0, count);
    final keys = CookKeys(step: step, count: count, onTurn: _turnTo, onDone: () => Navigator.of(context).pop());
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              controller: _pages,
              itemCount: count + 1,
              onPageChanged: ref.read(_where.notifier).turnTo,
              itemBuilder: (context, at) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(Space.lg, CookTop.heightOf(context) + Space.xl, Space.lg, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    at == count ? CookReady(recipe: recipe, eaten: widget.eaten, onAgain: () => _turnTo(0)) : CookStep(recipe: recipe, step: at),
                    const SizedBox(height: Space.xl),
                    // as much room as the keys take that float over it
                    Visibility(visible: false, maintainState: true, maintainAnimation: true, maintainSize: true, child: keys),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: CookTop(title: recipe.title, step: step, count: count),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: keys),
        ],
      ),
    );
  }
}
