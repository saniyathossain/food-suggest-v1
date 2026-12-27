import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/timer_strip.dart';
import 'package:pathya/app/foods_page.dart';
import 'package:pathya/app/more_page.dart';
import 'package:pathya/app/plan/plan_page.dart';
import 'package:pathya/app/recipes_page.dart';
import 'package:pathya/app/spotlight/ways_in.dart';
import 'package:pathya/app/tab_bar.dart';
import 'package:pathya/app/today/today_page.dart';
import 'package:pathya/app/top_bar.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/tab.dart';

/// The pages under two bars of glass. A page is made when it is first opened, then kept as it was left.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  final Map<AppTab, ScrollController> _opened = {};

  /// which pages have left their top: their large title is gone, so the bar takes its place
  final Set<AppTab> _scrolled = {};

  @override
  void dispose() {
    for (final scroll in _opened.values) {
      scroll.dispose();
    }
    super.dispose();
  }

  bool _onScroll(AppTab tab, ScrollNotification moved) {
    if (moved.metrics.axis != Axis.vertical) return false;
    final isScrolled = moved.metrics.pixels > TopBar.after;
    if (isScrolled != _scrolled.contains(tab)) setState(() => isScrolled ? _scrolled.add(tab) : _scrolled.remove(tab));
    return false;
  }

  /// the tab one is already on takes its page back to the top
  void _onChosen(AppTab tab, AppTab at) {
    if (tab != at) return ref.read(tabProvider.notifier).open(tab);
    final scroll = _opened[tab]!;
    if (!scroll.hasClients) return;
    final pace = paceOf(context, Pace.page);
    unawaited(pace == Duration.zero ? Future.sync(() => scroll.jumpTo(0)) : scroll.animateTo(0, duration: pace, curve: Curves.easeOutCubic));
  }

  static Widget _pageOf(AppTab tab) => switch (tab) {
    AppTab.today => const TodayPage(),
    AppTab.plan => const PlanPage(),
    AppTab.foods => const FoodsPage(),
    AppTab.recipes => const RecipesPage(),
    AppTab.more => const MorePage(),
  };

  static (String word, String glyph) _signOf(AppTab tab) => switch (tab) {
    AppTab.today => ('nav.today', Glyphs.home),
    AppTab.plan => ('nav.plan', Glyphs.plan),
    AppTab.foods => ('nav.foods', Glyphs.foods),
    AppTab.recipes => ('nav.recipes', Glyphs.recipes),
    AppTab.more => ('nav.more', Glyphs.more),
  };

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final at = ref.watch(tabProvider);
    final edges = MediaQuery.paddingOf(context);
    _opened.putIfAbsent(at, ScrollController.new);
    final isAndroid = context.isAndroid;
    final beside = isAndroid ? 0.0 : Space.lg;
    final page = Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: at.index,
              children: [
                for (final tab in AppTab.values)
                  if (_opened[tab] case final ScrollController scroll)
                    PrimaryScrollController(
                      controller: scroll,
                      // a page behind the others does not move
                      child: TickerMode(
                        enabled: tab == at,
                        child: NotificationListener<ScrollNotification>(onNotification: (moved) => _onScroll(tab, moved), child: _pageOf(tab)),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: edges.top + Bars.topOf(context),
            child: TopBar(title: translate(_signOf(at).$1), isShown: _scrolled.contains(at)),
          ),
          Positioned(top: edges.top + (Bars.topOf(context) - fingerOf(context)) / 2, right: isAndroid ? Space.xs : Space.md, child: const SearchDrop()),
          Positioned(
            left: beside,
            right: beside,
            bottom: isAndroid ? 0 : edges.bottom + Space.xs,
            child: Column(
              spacing: Space.sm,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: Space.lg - beside),
                  child: const Afloat(),
                ),
                TabBarOfGlass(
                  tabs: [for (final tab in AppTab.values) (word: translate(_signOf(tab).$1), glyph: _signOf(tab).$2)],
                  at: at.index,
                  onChosen: (index) => _onChosen(AppTab.values[index], at),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    // Android's back leads to Today before it leaves the app
    return PopScope(
      canPop: at == AppTab.today,
      onPopInvokedWithResult: (hasLeft, _) {
        if (!hasLeft) ref.read(tabProvider.notifier).open(AppTab.today);
      },
      child: page,
    );
  }
}
