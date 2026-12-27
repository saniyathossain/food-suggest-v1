import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pathya/infra/vault.dart';

/// An answer of the server as it was last seen.
class Copy {
  const Copy({required this.bytes, this.mark = ''});

  final Uint8List bytes;
  final String mark;
}

/// What the app has seen, to show it again at once and without a connection. Public answers lie in the folder the system may empty when the phone is
/// full; personal ones only in the [Vault].
class Copies {
  const Copies({required this.folder, required this.vault});

  final Directory folder;
  final Vault vault;

  static const _personal = 'copy ';

  File _fileOf(String name) => File('${folder.path}/${Uri.encodeComponent(name)}');

  Future<Copy?> read(String name, {required bool isPersonal}) async {
    if (isPersonal) {
      final kept = await vault.read('$_personal$name');
      final bytes = kept == null ? null : unpacked(kept);
      return bytes == null ? null : Copy(bytes: bytes);
    }
    try {
      final all = await _fileOf(name).readAsBytes();
      final end = all.indexOf(_lineEnd);
      return end < 0 ? null : Copy(mark: utf8.decode(all.sublist(0, end), allowMalformed: true), bytes: Uint8List.sublistView(all, end + 1));
    } on FileSystemException {
      return null;
    }
  }

  static const _lineEnd = 10;

  /// A copy that cannot be written is no fault worth telling: the page has its answer. [isWanted] is asked last of all for a personal one.
  Future<void> write(String name, Copy copy, {required bool isPersonal, bool Function()? isWanted}) async {
    if (isPersonal) return vault.write('$_personal$name', packed(copy.bytes), isWanted: isWanted);
    final file = _fileOf(name);
    final part = File('${file.path}.part');
    try {
      await folder.create(recursive: true);
      await part.writeAsBytes([...utf8.encode(copy.mark), _lineEnd, ...copy.bytes]);
      await part.rename(file.path);
    } on FileSystemException {
      return;
    }
  }

  static const _longest = Duration(days: 60);
  static const _mostBytes = 20 << 20;

  /// Old public copies go, and the oldest of what is more than a phone should give for them.
  Future<void> sweep() async {
    try {
      final files = [
        await for (final entry in folder.list())
          if (entry is File) (entry, await entry.stat()),
      ]..sort((one, other) => other.$2.modified.compareTo(one.$2.modified));
      final now = DateTime.now();
      var size = 0;
      for (final (file, about) in files) {
        size += about.size;
        if (size > _mostBytes || now.difference(about.modified) > _longest) await _remove(file);
      }
    } on FileSystemException {
      return; // no folder yet, or the system was faster
    }
  }

  /// The lists everybody starts from. All else says which page was opened, or where somebody lives.
  static final _everybodys = RegExp(r'^\w+ \S+ /(app/config|bootstrap|foods|recipes|posts)( season=now)?(\.part)?$');

  /// Takes away the copies that tell what one person looked at. A copy that is being written takes its real name meanwhile, so it looks again until
  /// nothing is left.
  Future<void> forgetOpened() async {
    for (var round = 0; round < 5; round += 1) {
      final left = await _opened();
      if (left.isEmpty) return;
      for (final file in left) {
        await _remove(file);
      }
    }
  }

  Future<List<File>> _opened() async {
    try {
      return [
        await for (final entry in folder.list())
          if (entry is File && !_everybodys.hasMatch(Uri.decodeComponent(entry.uri.pathSegments.last))) entry,
      ];
    } on FileSystemException {
      return const []; // no folder yet
    }
  }

  /// One that is already gone must not keep the others from going.
  Future<void> _remove(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      return;
    }
  }

  Future<void> drop(String name, {required bool isPersonal}) async {
    if (isPersonal) return vault.delete('$_personal$name');
    await _remove(_fileOf(name));
  }
}
