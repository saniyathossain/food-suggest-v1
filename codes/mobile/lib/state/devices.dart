import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';

/// Where this account is signed in. Always asked for anew and never kept: an old answer would hide a stranger.
final devicesProvider = FutureProvider.autoDispose<List<DeviceDto>>(
  (ref) => ref.watch(apiProvider).get('/me/devices', language: ref.watch(languageProvider).name, read: _read, isPersonal: true),
  retry: (count, error) => null,
);

List<DeviceDto> _read(Object? json, String at) => readList(json, at, DeviceDto.read);

/// Signs one of them out, or with null all but this phone.
final endDeviceProvider = Provider<Future<void> Function(int? device)>(
  (ref) => (device) async {
    final path = device == null ? '/me/devices' : '/me/devices/$device';
    try {
      await ref.read(apiProvider).send('DELETE', path, language: ref.read(languageProvider).name, read: readNothing, isPersonal: true);
    } on ApiError catch (error) {
      if (error.status != 404) rethrow;
    }
    ref.invalidate(devicesProvider);
  },
);
