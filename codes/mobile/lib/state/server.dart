import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/logger.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/session.dart';

/// Given by main: what the app was built as.
final buildProvider = Provider<Build>((ref) => throw StateError('main gives the build'));

/// The server the app talks to: the one it was built with. Only the debug build puts something else here (debug/servers.dart).
final serverProvider = Provider<String>((ref) => ref.watch(buildProvider).server);

/// Replaced by the debug tools; a production build looks at no call.
final onCallProvider = Provider<void Function(Call call)?>((ref) => null);

/// What carries the calls; null for the usual one. Tests put a server of their own here.
final clientProvider = Provider<Client?>((ref) => null);

final loggerProvider = Provider<Logger>((ref) {
  final logger = Logger(isOn: ref.watch(buildProvider).isDebug);
  ref.onDispose(logger.dispose);
  return logger;
});

final apiProvider = Provider<Api>((ref) {
  final build = ref.watch(buildProvider);
  final api = Api(
    server: ref.watch(serverProvider),
    version: build.version,
    client: ref.watch(clientProvider),
    onCall: ref.watch(onCallProvider),
    caller: Caller(
      device: ref.watch(phoneProvider).device,
      token: () => ref.read(sessionProvider)?.token,
      onRefused: (token) => ref.read(sessionProvider.notifier).onRefused(token),
      onAnswered: ({required isReached}) {
        if (ref.mounted) ref.read(connectionProvider.notifier).note(isReached: isReached);
      },
      onFault: () {
        if (ref.mounted) ref.read(counterProvider).note(AppEventKind.callFailed);
      },
    ),
  );
  ref.onDispose(api.close);
  return api;
});
