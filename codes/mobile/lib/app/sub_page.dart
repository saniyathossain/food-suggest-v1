import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/timer_strip.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/top_bar.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/preferences.dart';

/// Lays a page over the one that is open; a swipe from the left edge or its back key takes it away again.
void openPage(BuildContext context, Widget page) => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)));

/// A page over the tabs: about one thing, with the way back on a drop of glass.
class SubPage extends ConsumerStatefulWidget {
  const SubPage({required this.title, required this.slivers, this.note = '', this.onRefresh, this.screen, super.key});

  final String title;
  final String note;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;

  /// what kind of page it is, to be counted; null for a page that is only a step of another
  final AppScreen? screen;

  @override
  ConsumerState<SubPage> createState() => _SubPageState();
}

class _SubPageState extends ConsumerState<SubPage> {
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    if (widget.screen case final AppScreen screen) ref.read(counterProvider).noteScreen(screen);
  }

  bool _onScroll(ScrollNotification moved) {
    if (moved.metrics.axis != Axis.vertical) return false;
    final isScrolled = moved.metrics.pixels > TopBar.after;
    if (isScrolled != _isScrolled) setState(() => _isScrolled = isScrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: PageFrame(title: widget.title, note: widget.note, onRefresh: widget.onRefresh, isOverTabs: true, slivers: widget.slivers),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: edges.top + Bars.topOf(context),
            child: TopBar(title: widget.title, isShown: _isScrolled, hasBack: true),
          ),
          Positioned(top: edges.top + (Bars.topOf(context) - fingerOf(context)) / 2, left: context.isAndroid ? Space.xs : Space.md, child: const _Back()),
          Positioned(left: Space.lg, right: Space.lg, bottom: edges.bottom + Space.sm, child: const Afloat()),
        ],
      ),
    );
  }
}

/// The way back: a drop of glass over the page on an iPhone, an arrow in the bar on Android.
class _Back extends ConsumerWidget {
  const _Back();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sign = SizedBox.square(
      dimension: fingerOf(context),
      child: Center(child: Glyph(context.isAndroid ? Glyphs.arrowLeft : Glyphs.back, color: Look.of(context).palette.foreground)),
    );
    return Press(
      label: ref.watch(translateProvider)('profile.back'),
      // a form with something unsaved asks first
      onPressed: () => unawaited(Navigator.of(context).maybePop()),
      ink: InkRoom.pill,
      child: context.isAndroid ? sign : Glass(radius: BorderRadius.circular(Corner.full), child: sign),
    );
  }
}
