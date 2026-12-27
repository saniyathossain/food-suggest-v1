import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';

/// What a sign is about, each with one colour in the whole app. Green, amber and red of the advice are never among them.
enum Kind {
  day,
  food,
  cooking,
  water,
  medicine,
  health,
  night,
  reading,
  self,
  plain;

  Color toneIn(Palette palette) => switch (this) {
    day => palette.toneSun,
    food => palette.toneLeaf,
    cooking => palette.coral,
    water => palette.toneSky,
    medicine => palette.toneTeal,
    health => palette.toneRose,
    night || reading => palette.toneIris,
    self => palette.mango,
    plain => palette.mutedForeground,
  };

  static const _of = {
    day: [Glyphs.clock, Glyphs.sun, Glyphs.sunrise, Glyphs.sunset, Glyphs.plan, Glyphs.timer, Glyphs.energy],
    food: [Glyphs.foods, Glyphs.season, Glyphs.good, Glyphs.list, Glyphs.place, Glyphs.swap, Glyphs.family],
    cooking: [Glyphs.recipes, Glyphs.pot, Glyphs.meals, Glyphs.cutlery, Glyphs.spoon, Glyphs.calculator, Glyphs.video],
    water: [Glyphs.water, Glyphs.drop, Glyphs.language, Glyphs.rise, Glyphs.pie, Glyphs.footsteps, Glyphs.devices],
    medicine: [Glyphs.pill, Glyphs.doctor, Glyphs.check, Glyphs.show],
    health: [Glyphs.health, Glyphs.treat, Glyphs.body, Glyphs.allergy, Glyphs.warning],
    night: [Glyphs.moon, Glyphs.bell, Glyphs.lock],
    reading: [Glyphs.source, Glyphs.news, Glyphs.note, Glyphs.search],
    self: [Glyphs.idea, Glyphs.person, Glyphs.people, Glyphs.edit],
  };

  static final Map<String, Kind> _kinds = {
    for (final MapEntry(key: meal, value: glyph) in mealGlyphs.entries)
      if (meal.isNotEmpty) glyph: const {'dinner', 'bedtime', 'sehri', 'last-meal'}.contains(meal) ? night : day,
    for (final MapEntry(key: kind, value: glyphs) in _of.entries)
      for (final glyph in glyphs) glyph: kind,
  };

  /// quiet grey for a sign that says nothing about its kind
  static Kind of(String glyph) => _kinds[glyph] ?? plain;
}

/// An icon on a small tile in the colour of what it is about. It grows with the words beside it.
class Sign extends StatelessWidget {
  const Sign(this.glyph, {this.size = 34, this.kind, super.key});

  final String glyph;
  final double size;

  /// told by the icon itself by default
  final Kind? kind;

  /// the corner of an icon's tile, a share of its size
  static const double _corner = 0.32;

  static double sideOf(BuildContext context, double size) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5).scale(size);

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final side = sideOf(context, size);
    final tone = (kind ?? Kind.of(glyph)).toneIn(palette);
    return SizedBox.square(
      dimension: side,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(side * _corner),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tone.withValues(alpha: isDark ? 0.3 : 0.26),
              tone.withValues(alpha: isDark ? 0.17 : 0.15),
            ],
          ),
        ),
        child: Center(
          child: Glyph(glyph, size: side * 0.58, isSolid: true, color: Color.lerp(tone, palette.foreground, isDark ? 0.18 : 0.42)!),
        ),
      ),
    );
  }
}
