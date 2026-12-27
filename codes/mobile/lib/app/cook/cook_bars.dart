import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The upper edge of cook mode: the way out, the dish, and how far one is: a mark for every step.
class CookTop extends ConsumerWidget {
  const CookTop({required this.title, required this.step, required this.count, super.key});

  final String title;
  final int step;
  final int count;

  static const double _marks = 14;

  static double heightOf(BuildContext context) => MediaQuery.paddingOf(context).top + Bars.topOf(context) + _marks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final finger = fingerOf(context);
    return SizedBox(
      height: heightOf(context),
      child: Glass(
        child: Padding(
          padding: EdgeInsets.fromLTRB(Space.sm, MediaQuery.paddingOf(context).top, Space.sm, 0),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Press(
                      label: ref.watch(translateProvider)('cook.close'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Center(child: Glyph(Glyphs.close, size: 22, color: palette.foreground)),
                    ),
                    Expanded(
                      child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: look.strong),
                    ),
                    SizedBox(width: finger),
                  ],
                ),
              ),
              SizedBox(
                height: _marks,
                child: Row(
                  spacing: Space.xs,
                  children: [
                    for (var at = 0; at < count; at += 1)
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: AnimatedContainer(
                            duration: paceOf(context, Pace.base),
                            height: 4,
                            decoration: BoxDecoration(
                              color: at < step
                                  ? palette.primary
                                  : at == step
                                  ? palette.primary.withValues(alpha: 0.5)
                                  : palette.track,
                              borderRadius: BorderRadius.circular(Corner.full),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The lower edge: back and on.
class CookKeys extends ConsumerWidget {
  const CookKeys({required this.step, required this.count, required this.onTurn, required this.onDone, super.key});

  final int step;
  final int count;
  final ValueChanged<int> onTurn;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final isReady = step == count;
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, MediaQuery.paddingOf(context).bottom + Space.sm),
      child: Glass(
        radius: BorderRadius.circular(Corner.pane),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            spacing: 6,
            children: [
              if (step > 0)
                Expanded(
                  child: WordKey(words: translate('cook.back'), kind: KeyKind.soft, isWide: true, onPressed: () => onTurn(step - 1)),
                ),
              Expanded(
                flex: 2,
                child: isReady
                    ? WordKey(words: translate('cook.toRecipe'), isWide: true, onPressed: onDone)
                    : WordKey(words: translate(step == count - 1 ? 'cook.finish' : 'cook.next'), isWide: true, onPressed: () => onTurn(step + 1)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
