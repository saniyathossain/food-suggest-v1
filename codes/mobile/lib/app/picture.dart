import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/kept_image.dart';
import 'package:pathya/domain/links.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/server.dart';

/// A picture of the server, read at the width it is drawn in and faded in when it comes. While it is on its way, and when it is missing, its
/// place shows the sign of its food group on a wash of that group's colour, never an empty box.
class Picture extends ConsumerWidget {
  const Picture({required this.path, this.group = '', this.isCutout = false, this.signSize = 24, super.key});

  final String? path;
  final String group;
  final bool isCutout;
  final double signSize;

  /// a photo looks no sharper past this many dots to a point, and takes twice the memory at three
  static const double _sharpest = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stand = _Stand(group: group, size: signSize, isBare: isCutout);
    final from = pictureAddress(ref.watch(serverProvider), path);
    if (from == null) return stand;
    return LayoutBuilder(
      builder: (context, room) => Image(
        image: KeptImage(
          from,
          width: (room.maxWidth * min(MediaQuery.devicePixelRatioOf(context), _sharpest)).round(),
          pictures: ref.watch(phoneProvider).pictures,
        ),
        width: room.maxWidth,
        height: room.maxHeight,
        fit: isCutout ? BoxFit.contain : BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => stand,
        frameBuilder: (context, child, frame, isThere) =>
            isThere ? child : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: paceOf(context, Pace.base), curve: Curves.easeOut, child: child),
      ),
    );
  }
}

/// each food group's own tone, as on the web (components/kit/artwork.tsx)
Color toneOf(Palette palette, String group) => switch (group) {
  'grains' || 'kitchen' => palette.toneSun,
  'proteins' || 'fruits' => palette.coral,
  'lentils' || 'snacks' => palette.mango,
  'vegetables' => palette.toneLeaf,
  'dairy' => palette.toneSky,
  'sweets' || 'baby' => palette.toneRose,
  'drinks' => palette.toneTeal,
  'functional' => palette.aubergine,
  'processed' => palette.mutedForeground,
  _ => palette.primary,
};

class _Stand extends StatelessWidget {
  const _Stand({required this.group, required this.size, required this.isBare});

  final String group;
  final double size;

  /// a cut-out stands on what is behind it, and so does its sign
  final bool isBare;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final tone = toneOf(palette, group);
    final sign = Center(
      child: Glyph(groupGlyphs[group] ?? groupGlyphs['']!, size: size, color: Color.lerp(tone, palette.foreground, 0.3)!),
    );
    if (isBare) return sign;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.alphaBlend(tone.withValues(alpha: 0.3), palette.card), Color.alphaBlend(tone.withValues(alpha: 0.12), palette.pane)],
        ),
      ),
      child: sign,
    );
  }
}
