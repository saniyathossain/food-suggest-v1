import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/start.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/server.dart';

/// The app people get. It names no file of lib/debug, so none of the debug tools is in it.
Future<void> main() async {
  setLimits();
  final phone = await Phone.open();
  final app = ProviderContainer(overrides: [buildProvider.overrideWithValue(Build.read()), phoneProvider.overrideWithValue(phone)]);
  _countErrors(app);
  runApp(UncontrolledProviderScope(container: app, child: const PathyaApp()));
}

/// What nobody caught is counted and not printed: its words could name what somebody eats or has.
void _countErrors(ProviderContainer app) {
  void count() => app.read(counterProvider).note(AppEventKind.crashed);
  FlutterError.onError = (_) => count();
  PlatformDispatcher.instance.onError = (_, _) {
    count();
    return true;
  };
}
