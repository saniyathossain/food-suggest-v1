import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/timer_strip.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/sign.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/shelf.dart';

/// Every page: a large title that scrolls away under the top bar, then the page, with room left for what floats below.
class PageFrame extends ConsumerWidget {
  const PageFrame({required this.title, required this.slivers, this.note = '', this.onRefresh, this.isOverTabs = false, super.key});

  final String title;

  /// one quiet line under the title
  final String note;
  final List<Widget> slivers;

  /// What a pull at the top asks for again. A page without data of its own asks for what the whole app stands on; what is typed into a form stays.
  final Future<void> Function()? onRefresh;

  /// a page laid over the tabs: a back key above it, no tab bar below
  final bool isOverTabs;

  static Future<void> _common(WidgetRef ref) =>
      ref.read(shelfProvider).afresh(() => Future.wait([ref.refresh(startProvider.future), ref.refresh(configProvider.future)]));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final edges = MediaQuery.paddingOf(context);
    final below = isOverTabs ? 0 : Bars.bottomOf(context);
    final page = CustomScrollView(
      primary: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(Space.lg, edges.top + Bars.topOf(context) + (isOverTabs ? Space.sm : 0), Space.lg, Space.md),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(title, style: look.largeTitle)),
                if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: look.palette.mutedForeground)),
              ],
            ),
          ),
        ),
        ...slivers,
        const SliverToBoxAdapter(child: AfloatRoom()),
        SliverPadding(padding: EdgeInsets.only(bottom: edges.bottom + below + Space.xl)),
      ],
    );
    return RefreshIndicator(
      onRefresh: () async {
        unawaited(HapticFeedback.lightImpact());
        try {
          await (onRefresh ?? () => _common(ref))();
        } on Object catch (_) {
          // the page shows by itself what went wrong; the pull only ends
        }
      },
      edgeOffset: edges.top + Bars.topOf(context),
      color: look.palette.primary,
      backgroundColor: look.palette.popover,
      child: page,
    );
  }
}

/// The name of a part of a page.
class PartTitle extends StatelessWidget {
  const PartTitle(this.words, {required this.glyph, super.key});

  final String words;
  final String glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.lg, Space.xxl, Space.lg, Space.md),
    child: SignedTitle(glyph: glyph, words: words),
  );
}

/// The name of a part with its sign in front, on the first line however many follow.
class SignedTitle extends StatelessWidget {
  const SignedTitle({required this.glyph, required this.words, this.style, super.key});

  final String? glyph;
  final String words;

  /// the title's own by default
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final style = this.style ?? look.title;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize! * style.height!);
    // the sign and the first line stand on one middle, whichever of them is taller
    final apart = (Sign.sideOf(context, _sign) - line) / 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        if (glyph case final String sign)
          Padding(
            padding: EdgeInsets.only(top: max(0, -apart)),
            child: Sign(sign, size: _sign),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: glyph == null ? 0 : max(0, apart)),
            child: Semantics(header: true, child: Text(words, style: style)),
          ),
        ),
      ],
    );
  }

  static const double _sign = 30;
}

/// A part that stands on a pane of its own: its name, one quiet line, something at its right end, and what it shows.
class Pane extends StatelessWidget {
  const Pane({required this.child, this.title = '', this.glyph, this.lead = '', this.aside, super.key});

  final String title;

  /// the sign before the title
  final String? glyph;
  final String lead;
  final Widget? aside;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.pane, borderRadius: BorderRadius.circular(Corner.pane)),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title.isNotEmpty)
                Row(
                  spacing: Space.sm,
                  children: [
                    Expanded(
                      child: SignedTitle(glyph: glyph, words: title),
                    ),
                    ?aside,
                  ],
                ),
              if (lead.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: title.isEmpty ? 0 : 6),
                  child: Text(lead, style: look.small.copyWith(color: look.palette.mutedForeground)),
                ),
              if (title.isNotEmpty || lead.isNotEmpty) const SizedBox(height: Space.md),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// a rounded box of bones, by its left, top, width, height and corner
RRect bone(double left, double top, double width, double height, double corner) =>
    RRect.fromRectAndRadius(Rect.fromLTWH(left, top, width, height), Radius.circular(corner));
