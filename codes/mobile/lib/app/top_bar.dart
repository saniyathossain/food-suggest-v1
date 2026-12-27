import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// The page's name on glass, once its large title has scrolled away.
class TopBar extends StatelessWidget {
  const TopBar({required this.title, required this.isShown, super.key});

  /// how far a page is moved before its large title is gone
  static const double after = 36;

  final String title;
  final bool isShown;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isShown ? 1 : 0),
        duration: paceOf(context, Pace.base),
        curve: Curves.easeOut,
        builder: (context, strength, name) => Glass(
          strength: strength,
          child: Opacity(opacity: strength, child: name),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, left: Space.lg + touchTarget, right: Space.lg + touchTarget),
          child: Center(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Look.of(context).strong),
          ),
        ),
      ),
    ),
  );
}
