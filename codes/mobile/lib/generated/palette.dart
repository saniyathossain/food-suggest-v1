// Written by tools/generate.mjs. Do not edit: change the source and run `make mobile-types`.
// dart format off
import 'dart:ui';

/// every colour of the app, by the name it has on the web
class Palette {
  const Palette({required this.background, required this.foreground, required this.card, required this.popover, required this.primary, required this.primaryForeground, required this.primarySoft, required this.mainKey, required this.mainKeyInk, required this.secondary, required this.mutedForeground, required this.faintForeground, required this.border, required this.edgeNear, required this.avoid, required this.limit, required this.ok, required this.recommended, required this.avoidInk, required this.limitInk, required this.okInk, required this.recommendedInk, required this.toneLeaf, required this.toneSun, required this.toneSky, required this.toneRose, required this.toneIris, required this.toneTeal, required this.fruitMango, required this.fruitPapaya, required this.fruitLime, required this.fruitWater, required this.fruitMelon, required this.fruitAlmond, required this.pane, required this.track, required this.bone, required this.boneHi, required this.coral, required this.mango, required this.aubergine, required this.chart1, required this.chart2, required this.chart3, required this.chart4, required this.chart5, required this.chart6});

  final Color background;
  final Color foreground;
  final Color card;
  final Color popover;
  final Color primary;
  final Color primaryForeground;
  final Color primarySoft;
  final Color mainKey;
  final Color mainKeyInk;
  final Color secondary;
  final Color mutedForeground;
  final Color faintForeground;
  final Color border;
  final Color edgeNear;
  final Color avoid;
  final Color limit;
  final Color ok;
  final Color recommended;
  final Color avoidInk;
  final Color limitInk;
  final Color okInk;
  final Color recommendedInk;
  final Color toneLeaf;
  final Color toneSun;
  final Color toneSky;
  final Color toneRose;
  final Color toneIris;
  final Color toneTeal;
  final Color fruitMango;
  final Color fruitPapaya;
  final Color fruitLime;
  final Color fruitWater;
  final Color fruitMelon;
  final Color fruitAlmond;
  final Color pane;
  final Color track;
  final Color bone;
  final Color boneHi;
  final Color coral;
  final Color mango;
  final Color aubergine;
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;
  final Color chart6;

  /// between two palettes, for the change from light to dark
  static Palette lerp(Palette from, Palette to, double at) => Palette(
    background: Color.lerp(from.background, to.background, at)!,
    foreground: Color.lerp(from.foreground, to.foreground, at)!,
    card: Color.lerp(from.card, to.card, at)!,
    popover: Color.lerp(from.popover, to.popover, at)!,
    primary: Color.lerp(from.primary, to.primary, at)!,
    primaryForeground: Color.lerp(from.primaryForeground, to.primaryForeground, at)!,
    primarySoft: Color.lerp(from.primarySoft, to.primarySoft, at)!,
    mainKey: Color.lerp(from.mainKey, to.mainKey, at)!,
    mainKeyInk: Color.lerp(from.mainKeyInk, to.mainKeyInk, at)!,
    secondary: Color.lerp(from.secondary, to.secondary, at)!,
    mutedForeground: Color.lerp(from.mutedForeground, to.mutedForeground, at)!,
    faintForeground: Color.lerp(from.faintForeground, to.faintForeground, at)!,
    border: Color.lerp(from.border, to.border, at)!,
    edgeNear: Color.lerp(from.edgeNear, to.edgeNear, at)!,
    avoid: Color.lerp(from.avoid, to.avoid, at)!,
    limit: Color.lerp(from.limit, to.limit, at)!,
    ok: Color.lerp(from.ok, to.ok, at)!,
    recommended: Color.lerp(from.recommended, to.recommended, at)!,
    avoidInk: Color.lerp(from.avoidInk, to.avoidInk, at)!,
    limitInk: Color.lerp(from.limitInk, to.limitInk, at)!,
    okInk: Color.lerp(from.okInk, to.okInk, at)!,
    recommendedInk: Color.lerp(from.recommendedInk, to.recommendedInk, at)!,
    toneLeaf: Color.lerp(from.toneLeaf, to.toneLeaf, at)!,
    toneSun: Color.lerp(from.toneSun, to.toneSun, at)!,
    toneSky: Color.lerp(from.toneSky, to.toneSky, at)!,
    toneRose: Color.lerp(from.toneRose, to.toneRose, at)!,
    toneIris: Color.lerp(from.toneIris, to.toneIris, at)!,
    toneTeal: Color.lerp(from.toneTeal, to.toneTeal, at)!,
    fruitMango: Color.lerp(from.fruitMango, to.fruitMango, at)!,
    fruitPapaya: Color.lerp(from.fruitPapaya, to.fruitPapaya, at)!,
    fruitLime: Color.lerp(from.fruitLime, to.fruitLime, at)!,
    fruitWater: Color.lerp(from.fruitWater, to.fruitWater, at)!,
    fruitMelon: Color.lerp(from.fruitMelon, to.fruitMelon, at)!,
    fruitAlmond: Color.lerp(from.fruitAlmond, to.fruitAlmond, at)!,
    pane: Color.lerp(from.pane, to.pane, at)!,
    track: Color.lerp(from.track, to.track, at)!,
    bone: Color.lerp(from.bone, to.bone, at)!,
    boneHi: Color.lerp(from.boneHi, to.boneHi, at)!,
    coral: Color.lerp(from.coral, to.coral, at)!,
    mango: Color.lerp(from.mango, to.mango, at)!,
    aubergine: Color.lerp(from.aubergine, to.aubergine, at)!,
    chart1: Color.lerp(from.chart1, to.chart1, at)!,
    chart2: Color.lerp(from.chart2, to.chart2, at)!,
    chart3: Color.lerp(from.chart3, to.chart3, at)!,
    chart4: Color.lerp(from.chart4, to.chart4, at)!,
    chart5: Color.lerp(from.chart5, to.chart5, at)!,
    chart6: Color.lerp(from.chart6, to.chart6, at)!,
  );
}

const Palette lightPalette = Palette(
  background: Color(0xFFFCFBF8),
  foreground: Color(0xFF191610),
  card: Color(0xFFFFFFFF),
  popover: Color(0xFFFDFCFC),
  primary: Color(0xFFC03400),
  primaryForeground: Color(0xFFFFFFFF),
  primarySoft: Color(0xFFFFE7D7),
  mainKey: Color(0xFF17130E),
  mainKeyInk: Color(0xFFFFFFFF),
  secondary: Color(0x13494133),
  mutedForeground: Color(0xFF4B4741),
  faintForeground: Color(0xFF5C574F),
  border: Color(0x1A3E3A34),
  edgeNear: Color(0x3D5D5446),
  avoid: Color(0xFFDC2626),
  limit: Color(0xFFD97706),
  ok: Color(0xFF2563EB),
  recommended: Color(0xFF16A34A),
  avoidInk: Color(0xFF991B1B),
  limitInk: Color(0xFF854D0E),
  okInk: Color(0xFF1E40AF),
  recommendedInk: Color(0xFF166534),
  toneLeaf: Color(0xFF3FB171),
  toneSun: Color(0xFFE0A53E),
  toneSky: Color(0xFF41A9E1),
  toneRose: Color(0xFFEA7290),
  toneIris: Color(0xFF7C89E4),
  toneTeal: Color(0xFF2FACAC),
  fruitMango: Color(0xFFFFDF8C),
  fruitPapaya: Color(0xFFFFC7A6),
  fruitLime: Color(0xFFDFEDA3),
  fruitWater: Color(0xFFB9E0F6),
  fruitMelon: Color(0xFFB9E3D3),
  fruitAlmond: Color(0xFFF1DAC5),
  pane: Color(0xFFF3F1EC),
  track: Color(0x12191610),
  bone: Color(0x1C494133),
  boneHi: Color(0xD9FFFFFF),
  coral: Color(0xFFEF7B5C),
  mango: Color(0xFFEC9247),
  aubergine: Color(0xFFA177D7),
  chart1: Color(0xFFEE7E51),
  chart2: Color(0xFF2FACAC),
  chart3: Color(0xFFE2AE43),
  chart4: Color(0xFF668EE3),
  chart5: Color(0xFFED7593),
  chart6: Color(0xFFA177D7),
);

const Palette darkPalette = Palette(
  background: Color(0xFF100E0B),
  foreground: Color(0xFFF1F0EE),
  card: Color(0xFF1E1B18),
  popover: Color(0xFF201E19),
  primary: Color(0xFFF68A51),
  primaryForeground: Color(0xFF37170C),
  primarySoft: Color(0xFF422518),
  mainKey: Color(0xFFF5F3EF),
  mainKeyInk: Color(0xFF17130E),
  secondary: Color(0x1DD7D0C4),
  mutedForeground: Color(0xFFC6C4C0),
  faintForeground: Color(0xFFB3AFA7),
  border: Color(0x13FFFFFF),
  edgeNear: Color(0x33FFFFFF),
  avoid: Color(0xFFF87171),
  limit: Color(0xFFFBBF24),
  ok: Color(0xFF60A5FA),
  recommended: Color(0xFF4ADE80),
  avoidInk: Color(0xFFFCA5A5),
  limitInk: Color(0xFFFCD34D),
  okInk: Color(0xFF93C5FD),
  recommendedInk: Color(0xFF86EFAC),
  toneLeaf: Color(0xFF56BC86),
  toneSun: Color(0xFFD0A348),
  toneSky: Color(0xFF41A9E1),
  toneRose: Color(0xFFE2738E),
  toneIris: Color(0xFF8A97EB),
  toneTeal: Color(0xFF30ADA9),
  fruitMango: Color(0xFF624C17),
  fruitPapaya: Color(0xFF723C23),
  fruitLime: Color(0xFF485324),
  fruitWater: Color(0xFF264F66),
  fruitMelon: Color(0xFF265148),
  fruitAlmond: Color(0xFF534132),
  pane: Color(0xFF1C1915),
  track: Color(0x12FFFFFF),
  bone: Color(0x16FFFFFF),
  boneHi: Color(0x26FFFFFF),
  coral: Color(0xFFE77C5B),
  mango: Color(0xFFE18E4B),
  aubergine: Color(0xFFA983DA),
  chart1: Color(0xFFE97C48),
  chart2: Color(0xFF30ADA9),
  chart3: Color(0xFFC19531),
  chart4: Color(0xFF5F8DE4),
  chart5: Color(0xFFE86D8D),
  chart6: Color(0xFF9F73D6),
);
