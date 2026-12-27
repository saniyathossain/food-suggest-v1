import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// What there is to read: conditions, recipes and articles. The same for everybody, so the server is not told who asks.

final conditionProvider = FutureProvider.autoDispose.family<ConditionDetailDto, String>(
  (ref, slug) => kept(ref, '/conditions/${Uri.encodeComponent(slug)}', read: ConditionDetailDto.read, isTelling: true),
  retry: (count, error) => null,
);

final recipeProvider = FutureProvider.autoDispose.family<RecipeDto, String>(
  (ref, slug) => kept(
    ref,
    '/recipes/${Uri.encodeComponent(slug)}',
    read: RecipeDto.read,
    query: switch (ref.watch(peopleAtTableProvider(slug))) {
      null => const {},
      final people => {'servings': '$people'},
    },
  ),
  retry: (count, error) => null,
);

final postsProvider = FutureProvider<List<PostCardDto>>((ref) => kept(ref, '/posts', read: _readPosts), retry: (count, error) => null);

List<PostCardDto> _readPosts(Object? json, String at) => readList(json, at, PostCardDto.read);

final postProvider = FutureProvider.autoDispose.family<PostDto, String>(
  (ref, slug) => kept(ref, '/posts/${Uri.encodeComponent(slug)}', read: PostDto.read),
  retry: (count, error) => null,
);

/// The conditions of whoever holds the phone; none for a visitor. Read on the phone only: which recipe suits them is never asked of the server.
final myConditionsProvider = Provider.autoDispose<Set<String>>((ref) {
  if (ref.watch(sessionProvider.select((session) => session == null))) return const {};
  final self = ref.watch(peopleProvider).shown?.firstOrNull;
  return {for (final row in self?.conditions ?? const <ProfileConditionDto>[]) row.condition.slug};
});
