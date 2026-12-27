import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/spotlight/hits.dart';
import 'package:pathya/domain/search.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';
import 'package:pathya/state/tab.dart';

/// Lays the search over the page one is on, the keyboard up at once. A press beside it puts it away.
void openSpotlight(BuildContext context) {
  final pace = paceOf(context, Pace.base);
  unawaited(
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: ProviderScope.containerOf(context).read(translateProvider)('kit.dialog.close'),
        barrierColor: Look.of(context).palette.mainKey.withValues(alpha: 0.28),
        transitionDuration: pace,
        reverseTransitionDuration: paceOf(context, Pace.quick),
        pageBuilder: (_, _, _) => Spotlight(under: context),
        transitionsBuilder: (_, shown, _, panel) {
          final eased = CurvedAnimation(parent: shown, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
          return FadeTransition(
            opacity: eased,
            child: ScaleTransition(alignment: const Alignment(0, -0.85), scale: Tween(begin: 0.94, end: 1.0).animate(eased), child: panel),
          );
        },
      ),
    ),
  );
}

/// One field for pages, conditions, foods and recipes on a pane of glass; what is found grows under it. What the phone holds is there at the
/// letter, the server's answer joins it. What is typed is not kept: it may say something about a person's health.
class Spotlight extends ConsumerStatefulWidget {
  const Spotlight({this.under, super.key});

  /// the page the panel lies over, from which a hit is opened
  final BuildContext? under;

  @override
  ConsumerState<Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends ConsumerState<Spotlight> {
  final _typed = TextEditingController();
  Timer? _pause;

  /// what is written, for what the phone holds
  String _words = '';

  /// what the server is asked: a little later, when the finger rests
  String _asked = '';

  static const _rest = Duration(milliseconds: 180);

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _onTyped(String written) {
    final words = written.trim();
    _pause?.cancel();
    setState(() {
      _words = words;
      if (words.length < leastLetters) _asked = '';
    });
    if (words.length >= leastLetters) _pause = Timer(_rest, () => setState(() => _asked = words));
  }

  void _open(void Function(BuildContext context) open) {
    final under = widget.under;
    Navigator.of(context).pop();
    if (under != null && under.mounted) open(under);
  }

  void _openAll(BuildContext context) {
    ref.read(foodFilterProvider.notifier)
      ..only()
      ..search(_words);
    ref.read(tabProvider.notifier).open(AppTab.foods);
    Navigator.of(context).popUntil((page) => page.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final known = _words.isEmpty ? null : ref.watch(knownFoodsProvider(_words));
    final answer = _asked.isEmpty ? null : ref.watch(foundFoodsProvider(_asked));
    // the server's list takes the place of our own once it speaks of the same words
    final foods = (_asked == _words ? answer?.value : null) ?? known ?? const [];
    final hits = hitsOf(ref, _words, foods: foods);
    final isWaiting = _words.length >= leastLetters && (_asked != _words || (answer?.isLoading ?? false));
    final error = isWaiting ? null : answer?.error;
    final best = bestOf(hits, _words);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, media.viewInsets.bottom + Space.md),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Material(
              type: MaterialType.transparency,
              child: Glass(
                radius: BorderRadius.circular(Corner.pane),
                child: _Growing(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Line(controller: _typed, isWaiting: isWaiting, onChanged: _onTyped, onDone: best == null ? null : () => _open(best.open)),
                      const Hairline(),
                      Flexible(
                        child: _Found(
                          hits: hits,
                          best: best,
                          isWaiting: isWaiting,
                          error: error,
                          onRetry: () => ref.invalidate(foundFoodsProvider(_asked)),
                          onOpen: (hit) => _open(hit.open),
                          onAll: foods.length > (hits[HitKind.food]?.length ?? 0) ? () => _openAll(context) : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pane grows and shrinks with what is found; with less motion it simply has its size.
class _Growing extends StatelessWidget {
  const _Growing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(duration: Pace.base, curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: child);
}

/// The field without a box of its own: the pane is its box.
class _Line extends ConsumerWidget {
  const _Line({required this.controller, required this.isWaiting, required this.onChanged, required this.onDone});

  final TextEditingController controller;
  final bool isWaiting;
  final ValueChanged<String> onChanged;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final style = look.body.copyWith(fontSize: look.body.fontSize! + 2);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: Space.lg),
      child: Row(
        children: [
          AnimatedOpacity(
            opacity: isWaiting ? 0.35 : 1,
            duration: paceOf(context, Pace.base),
            child: Glyph(Glyphs.search, color: palette.foreground, growsWithText: true),
          ),
          Expanded(
            child: Semantics(
              label: controller.text.isEmpty ? null : translate('app.find.hint'),
              child: TextField(
                controller: controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                onEditingComplete: onDone ?? () {},
                style: style,
                cursorColor: palette.primary,
                decoration: InputDecoration(
                  hintText: translate('app.find.hint'),
                  hintStyle: style.copyWith(color: palette.mutedForeground),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.lg),
                ),
              ),
            ),
          ),
          Press(
            // the first press empties the field, the second puts the panel away
            label: translate(controller.text.isEmpty ? 'kit.dialog.close' : 'list.clearSearch'),
            onPressed: () {
              if (controller.text.isEmpty) return Navigator.of(context).pop();
              controller.clear();
              onChanged('');
            },
            child: SizedBox.square(
              dimension: 52,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: palette.secondary, shape: BoxShape.circle),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Glyph(Glyphs.close, size: 15, color: palette.mutedForeground),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Found extends ConsumerWidget {
  const _Found({
    required this.hits,
    required this.best,
    required this.isWaiting,
    required this.error,
    required this.onRetry,
    required this.onOpen,
    required this.onAll,
  });

  final Map<HitKind, List<Hit>> hits;
  final Hit? best;
  final bool isWaiting;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<Hit> onOpen;

  /// to the page of foods, when there are more than fit here
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final best = this.best;
    final rows = <Widget>[
      if (best != null) ...[_Name(translate('app.find.top')), _Row(hit: best, isBest: true, onPressed: () => onOpen(best))],
      for (final MapEntry(key: kind, value: group) in hits.entries)
        if (group.any((hit) => hit != best)) ...[
          _Name(translate(kind.word)),
          for (final hit in group)
            if (hit != best) _Row(hit: hit, onPressed: () => onOpen(hit)),
          if (kind == HitKind.food && onAll != null) _All(words: translate('app.find.all'), onPressed: onAll!),
        ],
      if (isWaiting && !hits.containsKey(HitKind.food))
        SizedBox(
          height: 3 * 60,
          child: Bones(shapes: _bones, label: translate('common.loading')),
        )
      else if (hits.isEmpty && error != null)
        Failed(error: error, onRetry: onRetry, isInPane: true)
      else if (hits.isEmpty)
        Said(glyph: Glyphs.nothing, words: translate('spotlight.none')),
    ];
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.sm),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: rows,
    );
  }

  static Iterable<RRect> _bones(Size size) sync* {
    for (final (at, share) in const [0.46, 0.34, 0.52].indexed) {
      final top = at * 60.0 + 10;
      yield bone(Space.sm, top, hitSign, hitSign, Corner.md);
      yield bone(Space.sm + hitSign + Space.md, top + 5, size.width * share, 13, Corner.sm);
      yield bone(Space.sm + hitSign + Space.md, top + 25, size.width * 0.28, 10, Corner.sm);
    }
  }
}

class _Name extends StatelessWidget {
  const _Name(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.sm, Space.md, Space.sm, Space.xs),
      child: Semantics(
        header: true,
        child: Text(words, style: look.small.copyWith(color: look.palette.mutedForeground)),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.hit, required this.onPressed, this.isBest = false});

  final Hit hit;
  final bool isBest;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Press(
      ink: InkRoom.inset,
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(color: isBest ? palette.primarySoft : null, borderRadius: BorderRadius.circular(Corner.lg)),
        child: Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: Row(
            spacing: Space.md,
            children: [
              hit.sign,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hit.name, style: look.strong),
                    if (hit.note.isNotEmpty) Text(hit.note, style: look.small.copyWith(color: palette.mutedForeground)),
                  ],
                ),
              ),
              Glyph(Glyphs.next, size: 16, color: palette.faintForeground),
            ],
          ),
        ),
      ),
    );
  }
}

class _All extends StatelessWidget {
  const _All({required this.words, required this.onPressed});

  final String words;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      ink: InkRoom.inset,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.sm + hitSign + Space.md, 11, Space.sm, 11),
        child: Text(words, style: look.strong.copyWith(color: look.palette.primary)),
      ),
    );
  }
}
