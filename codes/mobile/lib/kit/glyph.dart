import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// One icon of generated/icons.dart in one colour. It says nothing to a screen reader: the words beside it do.
class Glyph extends StatelessWidget {
  const Glyph(this.svg, {required this.color, this.size = 24, this.growsWithText = false, super.key});

  final String svg;
  final Color color;
  final double size;

  /// for a sign in a line of words: it follows the text size the reader chose
  final bool growsWithText;

  @override
  Widget build(BuildContext context) {
    final side = growsWithText ? MediaQuery.textScalerOf(context).scale(size) : size;
    return SvgPicture.string(svg, width: side, height: side, excludeFromSemantics: true, colorFilter: ColorFilter.mode(color, BlendMode.srcIn));
  }
}
