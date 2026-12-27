import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/shared/tokens.dart';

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
  TextStyle get title => _style(20, 1.25, 600, tight: -0.006);
  TextStyle get body => _style(16, 1.5, 400);
  TextStyle get strong => _style(16, 1.35, 600);
  TextStyle get small => _style(13.5, 1.4, 450);
  TextStyle get tab => _style(11, 1.35, 550);

  /// Bangla stands a little smaller on the same size, needs more room above and below, and is never tracked: tracking tears joined letters apart.
  TextStyle _style(double size, double height, double weight, {double tight = 0}) {
    final isBangla = language.isBangla;
    final isLarge = size >= 24;
    final latin = isLarge ? 'Allo Display' : 'Allo';
    return TextStyle(
      fontFamily: isBangla ? 'Potro Sans Bangla' : latin,
      fontFamilyFallback: [if (isBangla) latin else 'Potro Sans Bangla'],
      fontSize: size,
      height: isBangla ? height + 0.2 : height,
      fontWeight: weight >= 550 ? FontWeight.w600 : FontWeight.w400,
      fontVariations: [FontVariation.weight(weight)],
      letterSpacing: isBangla ? 0 : size * tight,
      color: palette.foreground,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }
}

ThemeData themeOf(Palette palette, Brightness brightness, Language language, {TargetPlatform? platform}) {
  final look = Look(palette: palette, language: language);
  return ThemeData(
    platform: platform,
    brightness: brightness,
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
  static double bottomOf(BuildContext context) => context.isAndroid ? 64 : 64 + Space.sm;
}
