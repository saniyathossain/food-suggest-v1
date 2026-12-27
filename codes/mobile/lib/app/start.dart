import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:pathya/infra/limits.dart';

/// First of all, in every build: how much the app may take.
void setLimits() {
  WidgetsFlutterBinding.ensureInitialized();
  Limits.set();
  // the pages run under the phone's own bars, also on an Android from before that was the rule
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  // the pictures of two or three long pages; Flutter's own hundred is a lot for a small phone
  PaintingBinding.instance.imageCache.maximumSizeBytes = 48 << 20;
}
