import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/notices.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/top_bar.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// Lays a page over the one that is open; a swipe from the left edge or its back key takes it away again.
void openPage(BuildContext context, Widget page) => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)));

/// A page over the tabs: about one thing, with the way back on a drop of glass.
class SubPage extends ConsumerStatefulWidget {
  const SubPage({required this.title, required this.slivers, this.note = '', this.onRefresh, super.key});

  final String title;
  final String note;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;

  @override
  ConsumerState<SubPage> createState() => _SubPageState();
}

class _SubPageState extends ConsumerState<SubPage> {
  bool _isScrolled = false;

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
            height: edges.top + Bars.top,
            child: TopBar(title: widget.title, isShown: _isScrolled),
          ),
          Positioned(
            top: edges.top + (Bars.top - touchTarget) / 2,
            left: Space.md,
            child: Press(
              label: ref.watch(translateProvider)('profile.back'),
              // a form with something unsaved asks first
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
              child: Glass(
                radius: BorderRadius.circular(Corner.full),
                child: SizedBox.square(
                  dimension: touchTarget,
                  child: Center(child: Glyph(Glyphs.back, color: Look.of(context).palette.foreground)),
                ),
              ),
            ),
          ),
          Positioned(left: Space.lg, right: Space.lg, bottom: edges.bottom + Space.sm, child: const Notices()),
        ],
      ),
    );
  }
}
