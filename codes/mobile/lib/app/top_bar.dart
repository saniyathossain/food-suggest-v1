import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// The page's name on glass, once its large title has scrolled away: in the middle on an iPhone, at the start on Android. The glass has no hard
/// edge below: what scrolls under it fades first.
class TopBar extends StatelessWidget {
  const TopBar({required this.title, required this.isShown, this.hasBack = false, super.key});

  /// how far a page is moved before its large title is gone
  static const double after = 36;

  /// the fade below the bar
  static const double _tail = 28;

  final String title;
  final bool isShown;

  /// a back key stands at the start of it
  final bool hasBack;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final isAndroid = context.isAndroid;
    final beside = Space.lg + fingerOf(context);
    // as much as the glass covers where it ends
    final cover = Glass.coversOf(isDark: Theme.of(context).brightness == Brightness.dark)[1];
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: isShown ? 1 : 0),
          duration: paceOf(context, Pace.base),
          curve: Curves.easeOut,
          builder: (context, strength, name) => Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              if (strength > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -_tail,
                  height: _tail,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        // eased, so that a bright picture shows no line where the glass ends
                        stops: const [0, 0.35, 0.7, 1],
                        colors: [
                          for (final share in const [1.0, 0.52, 0.15, 0.0]) look.palette.popover.withValues(alpha: cover * share * strength),
                        ],
                      ),
                    ),
                  ),
                ),
              Glass(
                strength: strength,
                child: Opacity(opacity: strength, child: name),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.only(top: top, left: isAndroid && !hasBack ? Space.lg : beside, right: isAndroid ? Space.lg : beside),
            child: Align(
              alignment: isAndroid ? AlignmentDirectional.centerStart : Alignment.center,
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: isAndroid ? look.title : look.strong),
            ),
          ),
        ),
      ),
    );
  }
}
