import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// Short points one under the other, each behind a small dot that stays beside its first line.
class Points extends StatelessWidget {
  const Points(this.points, {super.key});

  final List<String> points;

  static const double _dot = 5;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final style = look.body;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize! * style.height!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        for (final point in points)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SizedBox(
                height: line,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: look.palette.mutedForeground, shape: BoxShape.circle),
                    child: const SizedBox.square(dimension: _dot),
                  ),
                ),
              ),
              Expanded(child: Text(point, style: style)),
            ],
          ),
      ],
    );
  }
}
