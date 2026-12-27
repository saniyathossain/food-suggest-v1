import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

typedef TabSign = ({String word, String glyph});

/// The way between the main pages, on glass. On an iPhone a capsule floats over the page and its bead glides to the chosen one; on Android the bar
/// runs from edge to edge, down under the phone's own keys, with the bead behind the icon alone.
class TabBarOfGlass extends StatelessWidget {
  const TabBarOfGlass({required this.tabs, required this.at, required this.onChosen, super.key});

  final List<TabSign> tabs;
  final int at;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) => context.isAndroid ? _edgeToEdge(context) : _floating(context);

  Widget _floating(BuildContext context) {
    final palette = Look.of(context).palette;
    return Glass(
      radius: BorderRadius.circular(Corner.full),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Stack(
          children: [
            Positioned.fill(
              child: _Glide(at: at, count: tabs.length, child: const _Bead()),
            ),
            Row(
              children: [
                for (final (index, tab) in tabs.indexed)
                  Expanded(
                    child: Press(
                      onPressed: () => onChosen(index),
                      isSelected: index == at,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Glyph(tab.glyph, color: index == at ? palette.mainKeyInk : palette.mutedForeground),
                            _Word(tab.word, color: index == at ? palette.mainKeyInk : palette.mutedForeground),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const double _pillWidth = 56;
  static const double _pillHeight = 32;

  Widget _edgeToEdge(BuildContext context) {
    final palette = Look.of(context).palette;
    return Glass(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, MediaQuery.paddingOf(context).bottom),
          child: Stack(
            children: [
              Positioned(
                top: 6,
                left: 0,
                right: 0,
                height: _pillHeight,
                child: _Glide(
                  at: at,
                  count: tabs.length,
                  child: const Center(
                    child: SizedBox(width: _pillWidth, height: _pillHeight, child: _Bead()),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, tab) in tabs.indexed)
                    Expanded(
                      child: Press(
                        onPressed: () => onChosen(index),
                        isSelected: index == at,
                        ink: InkRoom.inset,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 3,
                            children: [
                              SizedBox(
                                height: _pillHeight,
                                child: Center(child: Glyph(tab.glyph, color: index == at ? palette.mainKeyInk : palette.mutedForeground)),
                              ),
                              _Word(tab.word, color: index == at ? palette.foreground : palette.mutedForeground),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Moves [child] to its share of the bar.
class _Glide extends StatelessWidget {
  const _Glide({required this.at, required this.count, required this.child});

  final int at;
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedAlign(
    alignment: Alignment(at / (count - 1) * 2 - 1, 0),
    duration: paceOf(context, Pace.page),
    curve: const Cubic(0.32, 0.72, 0, 1),
    child: FractionallySizedBox(widthFactor: 1 / count, heightFactor: 1, child: child),
  );
}

class _Bead extends StatelessWidget {
  const _Bead();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: Look.of(context).palette.mainKey, borderRadius: BorderRadius.circular(Corner.full)),
  );
}

/// Five names share one line: they grow a little with the reader's text, and a long one shrinks before it is cut.
class _Word extends StatelessWidget {
  const _Word(this.word, {required this.color});

  final String word;
  final Color color;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      word,
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      style: Look.of(context).tab.copyWith(color: color),
    ),
  );
}
