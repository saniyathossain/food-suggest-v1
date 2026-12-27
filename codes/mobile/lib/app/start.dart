import 'package:flutter/widgets.dart';
import 'package:pathya/infra/limits.dart';

/// First of all, in every build: how much the app may take.
void setLimits() {
  WidgetsFlutterBinding.ensureInitialized();
  Limits.set();
  // the pictures of two or three long pages; Flutter's own hundred is a lot for a small phone
  PaintingBinding.instance.imageCache.maximumSizeBytes = 48 << 20;
}
