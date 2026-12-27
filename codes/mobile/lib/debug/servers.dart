import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/server_address.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/server.dart';

/// The addresses used last, newest first, in one small file of the app's temporary folder: a debug convenience, so losing it is harmless.
class ServerNotes {
  ServerNotes({File? file}) : _file = file ?? File('${Directory.systemTemp.path}/pathya-debug-servers');

  static const _most = 5;
  final File _file;

  /// Nothing when the app was since built for another address: then the new build's own address counts.
  List<String> read({required String built}) {
    try {
      final [builtThen, ...used] = _file.readAsLinesSync();
      if (builtThen != built) return [];
      return [
        for (final line in used)
          if (cleanAddress(line, allowsPlain: true) case final String address) address,
      ];
    } on FileSystemException {
      return [];
    } on StateError {
      return []; // an empty file
    }
  }

  void write(List<String> addresses, {required String built}) {
    try {
      _file.writeAsStringSync([built, ...addresses.take(_most)].join('\n'));
    } on FileSystemException {
      return;
    }
  }
}

final serverNotesProvider = Provider<ServerNotes>((ref) => ServerNotes());

/// The addresses, the one in use first. The debug build reads `serverProvider` from here; a production build has no way to change it.
class DebugServers extends Notifier<List<String>> {
  @override
  List<String> build() {
    final built = ref.watch(buildProvider).server;
    return {...ref.watch(serverNotesProvider).read(built: built), built}.toList();
  }

  /// Moves to the address typed, once it has answered as Pathya. Returns what is wrong, or null.
  Future<String?> move(String typed) async {
    final address = cleanAddress(typed, allowsPlain: true);
    if (address == null) return 'Not an address the app may use. Plain http only reaches this machine or a private address.';
    final api = Api(server: address, version: ref.read(buildProvider).version, onCall: ref.read(onCallProvider), timeout: const Duration(seconds: 6));
    try {
      await api.get('/bootstrap', language: 'en', read: BootstrapDto.read);
    } on ApiError catch (error) {
      return error.isOffline ? '$address does not answer.' : '$address answered ${error.status}.';
    } on ShapeError catch (error) {
      return '$address runs another version: $error.';
    } finally {
      api.close();
    }
    final built = ref.read(buildProvider).server;
    state = {address, ...state.take(5), built}.toList();
    ref.read(serverNotesProvider).write(state, built: built);
    ref.read(loggerProvider).info('server.moved', {'address': address});
    return null;
  }
}

final debugServersProvider = NotifierProvider<DebugServers, List<String>>(DebugServers.new);
