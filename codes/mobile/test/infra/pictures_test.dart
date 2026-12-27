import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pathya/infra/pictures.dart';

import 'phone.dart';

const _rice = 'https://pathya.example/media/32';

http.Response _picture(List<int> bytes, {String kind = 'image/webp', int status = 200}) => http.Response.bytes(bytes, status, headers: {'content-type': kind});

void main() {
  late Directory folder;
  late List<Uri> asked;
  late Future<http.Response> Function() answer;
  late Pictures pictures;

  setUp(() {
    folder = Directory('${Directory.systemTemp.createTempSync('pathya-pictures').path}/pictures');
    addTearDown(() => folder.parent.deleteSync(recursive: true));
    asked = [];
    answer = () async => _picture([1, 2, 3]);
    pictures = Pictures(
      folder: folder,
      client: MockClient((request) {
        asked.add(request.url);
        return answer();
      }),
    );
  });

  Future<void> isKept(int many) => until(() => folder.existsSync() && folder.listSync().where((file) => !file.path.endsWith('.part')).length == many);

  test('a picture is asked for once, in a width the server keeps', () async {
    await pictures.read(_rice, width: 200);
    await isKept(1);
    expect(await pictures.read(_rice, width: 400), Uint8List.fromList([1, 2, 3]));
    expect(asked.map((one) => '$one'), ['$_rice?w=480']);
  });

  test('without a connection another width of it does, and a picture never seen fails', () async {
    await pictures.read(_rice, width: 100);
    await isKept(1);
    answer = () async => throw http.ClientException('gone');
    expect(await pictures.read(_rice, width: 900), hasLength(3));
    await expectLater(pictures.read('https://pathya.example/media/33', width: 100), throwsA(isA<http.ClientException>()));
  });

  test('what is no picture is neither shown nor kept', () async {
    for (final odd in [
      _picture([1], kind: 'text/html'),
      _picture([1], status: 404),
      _picture(Uint8List((4 << 20) + 1)),
    ]) {
      answer = () async => odd;
      await expectLater(pictures.read(_rice, width: 100), throwsA(isA<http.ClientException>()));
    }
    expect(folder.existsSync(), isFalse);
  });

  test('all of them go with the person who looked at them', () async {
    await pictures.read(_rice, width: 100);
    await isKept(1);
    await pictures.forget();
    expect(folder.existsSync(), isFalse);
    await pictures.forget();
  });
}
