import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';

/// The medicines somebody picked, on a ring, with a line between two that something is recorded about: a full line where it is important, a broken
/// one where care is enough. The list below says the same in words, so with large text, where the names have no room, the drawing stays away.
class LinkMap extends StatelessWidget {
  const LinkMap({required this.medicines, required this.drugs, required this.label, super.key});

  final List<MedicineCardDto> medicines;
  final List<DrugConflictDto> drugs;
  final String label;

  static const double _tallest = 250;
  static const double _largestText = 1.35;

  @override
  Widget build(BuildContext context) {
    if (medicines.length < 2 || MediaQuery.textScalerOf(context).scale(1) > _largestText) return const SizedBox.shrink();
    return Semantics(
      image: true,
      label: label,
      child: CustomPaint(
        size: const Size(double.infinity, _tallest),
        painter: _Ring(medicines: medicines, drugs: drugs, look: Look.of(context), scaler: MediaQuery.textScalerOf(context)),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring({required this.medicines, required this.drugs, required this.look, required this.scaler});

  final List<MedicineCardDto> medicines;
  final List<DrugConflictDto> drugs;
  final Look look;
  final TextScaler scaler;

  static const double _dot = 11;

  Palette get _palette => look.palette;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final reach = min(size.height / 2 - 38, size.width / 2 - 92);
    Offset at(int index, double far) => middle + Offset.fromDirection(index / medicines.length * 2 * pi - pi / 2, far);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _palette.border;
    canvas.drawCircle(middle, reach, line);
    final places = {for (final (index, medicine) in medicines.indexed) medicine.slug: at(index, reach)};
    for (final row in drugs) {
      if ((places[row.firstSlug], places[row.secondSlug]) case (final Offset from, final Offset to)) _link(canvas, from, to, middle, row.severity);
    }
    for (final (index, medicine) in medicines.indexed) {
      final place = at(index, reach);
      canvas
        ..drawCircle(place, _dot + 2, Paint()..color = _palette.pane)
        ..drawCircle(place, _dot, Paint()..color = medicineTone(_palette, medicine.groupSlug));
      _name(canvas, size, medicine.name, at(index, reach + 18), middle);
    }
  }

  void _link(Canvas canvas, Offset from, Offset to, Offset middle, Severity severity) {
    final isSerious = severity == Severity.serious;
    final bend = Offset.lerp(Offset.lerp(from, to, 0.5), middle, 0.5)!;
    final way = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = isSerious ? 3 : 2
      ..color = isSerious ? _palette.avoid : _palette.limit;
    if (isSerious) return canvas.drawPath(way, ink);
    for (final part in way.computeMetrics()) {
      for (var start = 0.0; start < part.length; start += 10) {
        canvas.drawPath(part.extractPath(start, start + 5), ink);
      }
    }
  }

  /// A name at the side of the ring grows away from it, so it never lies over a line.
  void _name(Canvas canvas, Size size, String name, Offset place, Offset middle) {
    final words = TextPainter(
      text: TextSpan(text: name, style: look.small),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
      ellipsis: '…',
    );
    final side = place.dx - middle.dx;
    final isMiddle = side.abs() < 24;
    words.layout(maxWidth: isMiddle ? size.width : max(24, side > 0 ? size.width - place.dx : place.dx));
    final left = isMiddle
        ? place.dx - words.width / 2
        : side > 0
        ? place.dx
        : place.dx - words.width;
    words
      ..paint(canvas, Offset(left, place.dy - words.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(_Ring old) => old.medicines != medicines || old.drugs != drugs || old.look != look || old.scaler != scaler;
}
