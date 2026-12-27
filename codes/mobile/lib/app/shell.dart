import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/foods_page.dart';
import 'package:pathya/app/more_page.dart';
import 'package:pathya/app/notices.dart';
import 'package:pathya/app/plan/plan_page.dart';
import 'package:pathya/app/recipes_page.dart';
import 'package:pathya/app/today/today_page.dart';
import 'package:pathya/app/top_bar.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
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

  static (String, String) _signOf(AppTab tab) => switch (tab) {
    AppTab.today => ('nav.today', Glyphs.home),
    AppTab.plan => ('nav.plan', Glyphs.plan),
    AppTab.foods => ('nav.foods', Glyphs.search),
    AppTab.recipes => ('nav.recipes', Glyphs.recipes),
    AppTab.more => ('nav.more', Glyphs.more),
  };

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final at = ref.watch(tabProvider);
    final edges = MediaQuery.paddingOf(context);
    _opened.putIfAbsent(at, ScrollController.new);
    return Scaffold(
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
            height: edges.top + Bars.top,
            child: TopBar(title: translate(_signOf(at).$1), isShown: _scrolled.contains(at)),
          ),
          Positioned(
            left: Space.lg,
            right: Space.lg,
            bottom: edges.bottom + Space.xs,
            child: Column(
              spacing: Space.sm,
              children: [
                const Notices(),
                _TabBar(
                  tabs: [for (final tab in AppTab.values) (translate(_signOf(tab).$1), _signOf(tab).$2)],
                  at: at.index,
                  onChosen: (index) => _onChosen(AppTab.values[index], at),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.tabs, required this.at, required this.onChosen});

  final List<(String, String)> tabs;
  final int at;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Glass(
      radius: BorderRadius.circular(Corner.full),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(at / (tabs.length - 1) * 2 - 1, 0),
                duration: paceOf(context, Pace.page),
                curve: const Cubic(0.32, 0.72, 0, 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: look.palette.mainKey, borderRadius: BorderRadius.circular(Corner.full)),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (index, (word, glyph)) in tabs.indexed)
                  Expanded(
                    child: Press(
                      onPressed: () => onChosen(index),
                      isSelected: index == at,
                      child: _Tab(word: word, glyph: glyph, color: index == at ? look.palette.mainKeyInk : look.palette.mutedForeground),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.word, required this.glyph, required this.color});

  final String word;
  final String glyph;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Glyph(glyph, color: color),
        // five names share one line: they grow a little with the reader's text, and a long one shrinks before it is cut
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            word,
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
            style: Look.of(context).tab.copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}
