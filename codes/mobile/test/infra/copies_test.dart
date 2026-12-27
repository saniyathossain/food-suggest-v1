import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/infra/copies.dart';
import 'package:pathya/infra/vault.dart';

import 'phone.dart';

/// A folder that first names a copy which has meanwhile taken its real name, as happens while a page is being kept.
class _Busy extends Fake implements Directory {
  _Busy(this.real);

  final Directory real;
  int _asked = 0;

  @override
  String get path => real.path;

  @override
  Future<Directory> create({bool recursive = false}) => real.create(recursive: recursive);

  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) async* {
    _asked += 1;
    if (_asked == 1) yield File('${real.path}/${Uri.encodeComponent('bn https://pathya.example /foods/milk')}.part');
    yield* real.list();
  }
}

void main() {
  test('every opened page is forgotten, also when one copy is no longer where it was', () async {
    final real = Directory.systemTemp.createTempSync('pathya-copies');
    addTearDown(() => real.deleteSync(recursive: true));
    final copies = Copies(folder: _Busy(real), vault: Vault(MemoryStore()));
    for (final page in ['/foods/rice', '/foods/milk', '/conditions/diabetes', '/bootstrap']) {
      await copies.write('bn https://pathya.example $page', Copy(bytes: Uint8List(1)), isPersonal: false);
    }
    await copies.forgetOpened();
    expect([for (final file in real.listSync()) Uri.decodeComponent(file.uri.pathSegments.last)], ['bn https://pathya.example /bootstrap']);
  });
}
