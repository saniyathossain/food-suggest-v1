import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// The pictures of the server, kept on the phone: each is fetched once, and still there without a connection. The server never changes a picture
/// under its address, so a kept one is never asked for again. The system may empty the folder when the phone is full.
class Pictures {
  Pictures({required this.folder, http.Client? client}) : _client = client ?? http.Client();

  final Directory folder;
  final http.Client _client;

  /// The widths the server keeps (services/media.rs). Asking for one of these, and no other, finds the same copy again from every page.
  static const widths = [160, 480, 960, 1600];

  static const _longestWait = Duration(seconds: 15);
  static const _mostBytes = 4 << 20;
  static const _mostKept = 60 << 20;

  void close() => _client.close();

  /// The picture at [address], as wide as [width] dots needs. Without a connection any other width of it does.
  Future<Uint8List> read(String address, {required int width}) async {
    final fitting = widths.firstWhere((one) => one >= width, orElse: () => widths.last);
    final kept = await _kept(address, fitting);
    if (kept != null) return kept;
    try {
      final fresh = await _fetch(address, fitting);
      unawaited(_keep(address, fitting, fresh));
      return fresh;
    } on Exception {
      for (final other in widths.reversed) {
        final instead = await _kept(address, other);
        if (instead != null) return instead;
      }
      rethrow;
    }
  }

  File _fileOf(String address, int width) => File('${folder.path}/${Uri.encodeComponent(Uri.parse(address).path)} $width');

  Future<Uint8List?> _kept(String address, int width) async {
    try {
      final bytes = await _fileOf(address, width).readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } on FileSystemException {
      return null;
    }
  }

  Future<Uint8List> _fetch(String address, int width) async {
    final from = Uri.parse(address).replace(queryParameters: {'w': '$width'});
    final answer = await _client.get(from).timeout(_longestWait);
    final isPicture = answer.headers['content-type']?.startsWith('image/') ?? false;
    if (answer.statusCode != 200 || !isPicture || answer.bodyBytes.length > _mostBytes) throw http.ClientException('no picture: ${answer.statusCode}', from);
    return answer.bodyBytes;
  }

  /// written beside its place first, so a half-written one is never shown
  Future<void> _keep(String address, int width, Uint8List bytes) async {
    final file = _fileOf(address, width);
    final part = File('${file.path}.part');
    try {
      await folder.create(recursive: true);
      await part.writeAsBytes(bytes);
      await part.rename(file.path);
    } on FileSystemException {
      return; // the picture is on the page; it is fetched again next time
    }
  }

  /// The oldest go once there is more than a phone should give for them.
  Future<void> sweep() async {
    try {
      final files = [
        await for (final entry in folder.list())
          if (entry is File) (entry, await entry.stat()),
      ]..sort((one, other) => other.$2.modified.compareTo(one.$2.modified));
      var size = 0;
      for (final (file, about) in files) {
        size += about.size;
        if (size > _mostKept) await file.delete();
      }
    } on FileSystemException {
      return; // no folder yet, or the system was faster
    }
  }

  /// All of them: which are there tells what somebody looked at.
  Future<void> forget() async {
    try {
      await folder.delete(recursive: true);
    } on FileSystemException {
      return; // nothing was kept
    }
  }
}
