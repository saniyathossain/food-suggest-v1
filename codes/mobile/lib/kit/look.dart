import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/shared/tokens.dart';

const _text = 'Allo';
const _display = 'Allo Display';
const _bangla = 'Potro Sans Bangla';

/// Every face the app writes with. Nothing on a page may wear the phone's own (test/app/fonts_test.dart).
const appFaces = {_text, _display, _bangla};

/// The colours and the type of the app, carried by the theme so that light glides into dark.
class Look extends ThemeExtension<Look> {
  const Look({required this.palette, required this.language});

  final Palette palette;
  final Language language;

  static Look of(BuildContext context) => Theme.of(context).extension<Look>()!;

  @override
  Look copyWith({Palette? palette, Language? language}) => Look(palette: palette ?? this.palette, language: language ?? this.language);

  @override
  Look lerp(Look? other, double t) => other == null ? this : Look(palette: Palette.lerp(palette, other.palette, t), language: other.language);

  TextStyle get largeTitle => _style(30, 1.12, 640, tight: -0.026);
  TextStyle get title => _style(20, 1.25, 600, tight: -0.015);
  TextStyle get body => _style(16, 1.5, 400);
  TextStyle get strong => _style(16, 1.35, 600);
  TextStyle get small => _style(13.5, 1.4, 450);
  TextStyle get tab => _style(11, 1.35, 550);

  /// Bangla stands a little smaller on the same size, needs more room above and below, and is never tracked: tracking tears joined letters apart.
  TextStyle _style(double size, double height, double weight, {double tight = 0}) {
    final isBangla = language.isBangla;
    // from the size of a section's title up, as on the website
    final isLarge = size >= 20;
    final latin = isLarge ? _display : _text;
    return TextStyle(
      fontFamily: isBangla ? _bangla : latin,
      // the large cut holds letters and figures only: any other sign comes from the text cut, never from the phone's own face
      fontFamilyFallback: [if (isBangla) latin else _bangla, if (isLarge) _text],
      fontSize: size,
      height: isBangla ? height + 0.2 : height,
      // the large cut has a second axis: its corners all round
      fontVariations: [if (isLarge) const FontVariation('ROND', 100)],
      letterSpacing: isBangla ? 0 : size * tight,
      wordSpacing: isLarge && !isBangla ? size * 0.06 : 0,
      color: palette.foreground,
      leadingDistribution: TextLeadingDistribution.even,
    ).weighing(weight);
  }
}

extension Weighing on TextStyle {
  /// Another weight in both scripts: the Latin faces slide along an axis, the Bangla face has two files to choose from.
  TextStyle weighing(double weight) => copyWith(
    fontWeight: weight >= 550 ? FontWeight.w600 : FontWeight.w400,
    fontVariations: [
      FontVariation.weight(weight),
      for (final axis in fontVariations ?? const <FontVariation>[])
        if (axis.axis != 'wght') axis,
    ],
  );
}

ThemeData themeOf(Palette palette, Brightness brightness, Language language, {TargetPlatform? platform}) {
  final look = Look(palette: palette, language: language);
  return ThemeData(
    platform: platform,
    brightness: brightness,
    // what a widget of the framework writes by itself wears our faces too
    fontFamily: language.isBangla ? _bangla : _text,
    fontFamilyFallback: [if (language.isBangla) _text else _bangla],
    scaffoldBackgroundColor: palette.background,
    colorScheme: ColorScheme.fromSeed(seedColor: palette.primary, brightness: brightness, surface: palette.background, primary: palette.primary),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: TextTheme(bodyMedium: look.body),
    extensions: [look],
  );
}

/// How long a change may take: no time at all when the phone asks for less motion.
Duration paceOf(BuildContext context, Duration usual) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : usual;

/// Which phone a page is dressed for. It comes from the theme, so a test and the debug build can wear either.
extension Dress on BuildContext {
  bool get isAndroid => Theme.of(this).platform == TargetPlatform.android;
}

/// The least size of what is pressed: Android asks for a little more.
double fingerOf(BuildContext context) => context.isAndroid ? 48 : touchTarget;

/// The space the two glass bars take from a page.
abstract final class Bars {
  static double topOf(BuildContext context) => context.isAndroid ? 60 : 52;
  static double bottomOf(BuildContext context) => dockOf(context) + Space.sm;

  /// the names in the tab bar grow no further: five of them share one line
  static const double mostTabText = 1.4;

  /// the tab bar with its names, and drawn in to one sign
  static double dockOf(BuildContext context) {
    final word = Look.of(context).tab;
    return 43 + MediaQuery.textScalerOf(context).clamp(maxScaleFactor: mostTabText).scale(word.fontSize!) * word.height!;
  }

  static const double dockSmall = 50;
}
