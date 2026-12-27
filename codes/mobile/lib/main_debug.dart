import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/start.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/debug/frames.dart';
import 'package:pathya/debug/servers.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/debug/tools.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/logger.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/server.dart';

/// `--dart-define=DRESS=android` shows the Android look on the iPhone's simulator; the phone underneath stays what it is.
const TargetPlatform? _dress = String.fromEnvironment('DRESS') == 'android' ? TargetPlatform.android : null;

/// The app we test with: the same app under the debug tools.
Future<void> main() async {
  setLimits();
  final build = Build.read();
  final calls = CallStore();
  final speed = SpeedWatch(frames: FrameWatch())..start();
  final logger = Logger(isOn: true)
    ..info('app.started', {'server': ServerNotes().read(built: build.server).firstOrNull ?? build.server, 'version': build.version});
  _catchErrors(logger);

  final phone = await Phone.open(onFailed: (what) => logger.error('vault.failed', {'what': what}));

  void onCall(Call call) {
    calls.add(call);
    speed.onCall(call);
    if (call.hasFailed) logger.warning('api.failed', {'path': call.path, 'status': call.status, 'failure': call.failure, 'request_id': call.requestId});
  }

  runApp(
    ProviderScope(
      overrides: [
        buildProvider.overrideWithValue(build),
        phoneProvider.overrideWithValue(phone),
        onCallProvider.overrideWithValue(onCall),
        loggerProvider.overrideWithValue(logger),
        serverProvider.overrideWith((ref) => ref.watch(debugServersProvider).first),
      ],
      child: PathyaApp(
        platform: _dress,
        over: (context, page) => DebugTools(calls: calls, speed: speed, child: page!),
      ),
    ),
  );
}

/// What nobody caught goes to the log too, beside where Flutter already writes it.
void _catchErrors(Logger logger) {
  final usual = FlutterError.onError;
  FlutterError.onError = (details) {
    usual?.call(details);
    logger.error('app.error', {'what': details.exceptionAsString(), 'where': details.context?.toDescription() ?? ''});
  };
  PlatformDispatcher.instance.onError = (error, trace) {
    logger.error('app.error', {'what': '$error', 'where': '$trace'.split('\n').take(4).join(' | ')});
    return false;
  };
}
