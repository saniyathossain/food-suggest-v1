import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/settings.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/shelf.dart';

final configProvider = FutureProvider<AppConfigDto>((ref) => kept(ref, '/app/config', read: AppConfigDto.read), retry: (count, error) => null);

/// What the server settled, or what was built in while it has not said anything yet.
final settingsProvider = Provider<Settings>((ref) {
  final said = ref.watch(configProvider).value;
  final settings = said == null ? const Settings() : Settings.from(said);
  ref.watch(apiProvider).timeout = settings.timeout;
  return settings;
});

/// This app is older than the server still speaks to.
final isTooOldProvider = Provider<bool>((ref) => isOlder(ref.watch(buildProvider).version, ref.watch(settingsProvider).leastVersion));
