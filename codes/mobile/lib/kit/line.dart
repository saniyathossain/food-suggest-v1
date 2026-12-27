import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';

/// A sign and a few quiet words beside it: "12 min", "Rice, bread and grains".
class SignedWords extends StatelessWidget {
  const SignedWords({required this.glyph, required this.words, this.color, super.key});

  final String glyph;
  final String words;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final style = look.small.copyWith(color: color ?? look.palette.mutedForeground);
    return Row(
      mainAxisSize: MainAxisSize.min,
      // the sign stands beside the first line, however many follow
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(style.fontSize! * style.height!),
          child: Center(widthFactor: 1, child: Glyph(glyph, size: 16, color: style.color!, growsWithText: true)),
        ),
        Flexible(child: Text(words, style: style)),
      ],
    );
  }
}

/// Words at the start and at the end of one line; with large text the end goes under the start.
class Ends extends StatelessWidget {
  const Ends({required this.start, required this.end, super.key});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [start, end]),
  );
}

/// The thin line between two rows, from where their words begin.
class Hairline extends StatelessWidget {
  const Hairline({this.indent = 0, super.key});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: indent),
    child: SizedBox(height: 0.75, child: ColoredBox(color: Look.of(context).palette.border)),
  );
}
