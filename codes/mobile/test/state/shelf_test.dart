import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/shelf.dart';

import '../infra/phone.dart';

final _verdict = FutureProvider<FoodVerdictDto>((ref) => kept(ref, '/x', read: FoodVerdictDto.read), retry: (count, error) => null);

Response _said(String reason, {String mark = ''}) =>
    jsonAnswer({'condition': 'gout', 'verdict': 'limit', 'reason': reason}, headers: {if (mark.isNotEmpty) 'etag': mark});

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  late RealPhone real;
  setUp(() => real = RealPhone());

  Future<(ProviderContainer, List<String>)> open(Future<Response> Function(Request) answer) async {
    final app = ProviderContainer.test(overrides: onPhone(await real.open(), answer: answer));
    final seen = <String>[];
    app.listen(_verdict, (_, now) {
      if (now case AsyncData(:final value)) seen.add(value.reason);
      if (now case AsyncError(:final error)) seen.add('$error');
    });
    return (app, seen);
  }

  test('the copy of last time comes first, then what the server says now', () async {
    final (_, first) = await open((_) async => _said('old'));
    await real.keeps('"reason":"old"');
    expect(first, ['old']);
    // a server is slower than the disk, also while the computer is busy
    final (_, second) = await open((_) => Future.delayed(const Duration(milliseconds: 300), () => _said('new')));
    await until(() => second.length > 1);
    expect(second, ['old', 'new']);
  });

  test('the server is asked only for what changed since the copy', () async {
    await open((_) async => _said('old', mark: '"1"'));
    await real.keeps('"reason":"old"');
    Request? asked;
    final (_, seen) = await open((request) async {
      asked = request;
      return Response('', 304);
    });
    await _settle();
    expect(asked?.headers['if-none-match'], '"1"');
    expect(seen, ['old']);
  });

  test('without a connection the copy stays, and without a copy the page can say so', () async {
    final (_, nothing) = await open((_) async => throw ClientException('gone'));
    await until(() => nothing.isNotEmpty);
    expect(nothing.single, startsWith('ApiError 0'));
    await open((_) async => _said('old'));
    await real.keeps('"reason":"old"');
    final (app, seen) = await open((_) async => throw ClientException('gone'));
    await _settle();
    expect((seen.single, app.read(connectionProvider)), ('old', false));
  });

  test('a pulled page waits for the server and does not stop at the copy', () async {
    await open((_) async => _said('old'));
    await real.keeps('"reason":"old"');
    var words = 'old';
    final (app, _) = await open((_) async => _said(words));
    await _settle();
    words = 'new';
    final body = await app.read(shelfProvider).afresh(() => app.refresh(_verdict.future));
    expect(body.reason, 'new');
  });

  test('what is gone from the server goes from the phone too', () async {
    await open((_) async => _said('old'));
    await real.keeps('"reason":"old"');
    final (_, seen) = await open((_) async => jsonAnswer({'error': 'not found', 'code': 'not_found'}, status: 404));
    await _settle();
    expect(seen.first, 'old');
    await _settle();
    expect(seen.last, startsWith('ApiError 404'));
    expect(real.readable, isNot(contains('"reason":"old"')));
  });

  test('an answer this version cannot read is a fault, not a crash', () async {
    final (app, _) = await open((_) async => jsonAnswer({'condition': 'gout'}));
    await _settle();
    expect(app.read(_verdict).error, isA<ShapeError>());
  });
}
