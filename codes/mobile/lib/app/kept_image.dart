import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/infra/pictures.dart';

/// A picture that [Pictures] keeps, for Flutter to draw. Two of the same address and width are one in the memory.
@immutable
class KeptImage extends ImageProvider<KeptImage> {
  const KeptImage(this.address, {required this.width, required this.pictures});

  final String address;

  /// in dots of the screen
  final int width;
  final Pictures pictures;

  @override
  Future<KeptImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(KeptImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _read(decode), scale: 1, debugLabel: address);

  Future<ui.Codec> _read(ImageDecoderCallback decode) async {
    try {
      final bytes = await pictures.read(address, width: width);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return await decode(buffer, getTargetSize: (wide, high) => ui.TargetImageSize(width: wide > width ? width : null));
    } on Object {
      // Flutter would keep the failure for as long as the app runs
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is KeptImage && other.address == address && other.width == width;

  @override
  int get hashCode => Object.hash(address, width);
}
