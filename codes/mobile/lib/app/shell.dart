import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/timer_strip.dart';
import 'package:pathya/app/foods_page.dart';
import 'package:pathya/app/me_drop.dart';
import 'package:pathya/app/more_page.dart';
import 'package:pathya/app/notices.dart';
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

  /// the tab bar draws in while a page is read downwards and comes back on the way up
  final _isSmall = ValueNotifier(false);
  double _turnedAt = 0;

  @override
  void dispose() {
    for (final scroll in _opened.values) {
      scroll.dispose();
    }
    _isSmall.dispose();
    super.dispose();
  }

  bool _onScroll(AppTab tab, ScrollNotification moved) {
    if (moved.metrics.axis != Axis.vertical) return false;
    final isScrolled = moved.metrics.pixels > TopBar.after;
    if (isScrolled != _scrolled.contains(tab)) setState(() => isScrolled ? _scrolled.add(tab) : _scrolled.remove(tab));
    _drawIn(moved.metrics);
    return false;
  }

  /// how far a page goes one way before the bar follows
  static const double _turn = 28;

  void _drawIn(ScrollMetrics at) {
    // pulled past its end, or a screen reader looks for the five names
    if (at.outOfRange || MediaQuery.accessibleNavigationOf(context)) return;
    if (at.pixels < TopBar.after) {
      _isSmall.value = false;
      _turnedAt = at.pixels;
      return;
    }
    final moved = at.pixels - _turnedAt;
    // on the way it already goes, the turning point goes along
    if (_isSmall.value ? moved > 0 : moved < 0) _turnedAt = at.pixels;
    if (moved.abs() > _turn && _isSmall.value != moved > 0) {
      _isSmall.value = moved > 0;
      _turnedAt = at.pixels;
    }
  }

  /// the tab one is already on takes its page back to the top
  void _onChosen(AppTab tab, AppTab at) {
    if (tab != at) {
      _isSmall.value = false;
      _turnedAt = _opened[tab]?.positions.firstOrNull?.pixels ?? 0;
      return ref.read(tabProvider.notifier).open(tab);
    }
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

  /// in the bar, where a name has little room
  static String _wordOf(AppTab tab) => tab == AppTab.plan ? 'app.tabPlan' : _signOf(tab).$1;

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final at = ref.watch(tabProvider);
    final edges = MediaQuery.paddingOf(context);
    _opened.putIfAbsent(at, ScrollController.new);
    final isAndroid = context.isAndroid;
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
          Positioned(top: edges.top + (Bars.topOf(context) - fingerOf(context)) / 2, right: isAndroid ? Space.xs : Space.md, child: const MeDrop()),
          Positioned(
            left: Space.md,
            right: Space.md,
            bottom: edges.bottom + (isAndroid ? Space.sm : Space.xs),
            child: Column(
              spacing: Space.sm,
              children: [
                const Notices(),
                TabBarOfGlass(
                  tabs: [for (final tab in AppTab.values) (word: translate(_wordOf(tab)), glyph: _signOf(tab).$2)],
                  at: at.index,
                  isSmall: _isSmall,
                  search: const SearchDrop(),
                  strip: const TimerStrip(),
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
