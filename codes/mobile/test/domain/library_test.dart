import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/articles.dart';
import 'package:pathya/domain/links.dart';
import 'package:pathya/domain/recipes.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

import '../infra/phone.dart';

PostCardDto _post(String slug, {List<String> tags = const [], String day = '2026-11-01', int minutes = 2}) =>
    PostCardDto(slug: slug, title: slug, excerpt: 'about $slug', tags: tags, readingMinutes: minutes, publishedOn: day);

RecipeCardDto _recipe(String slug, {int minutes = 10, RecipeKind kind = RecipeKind.main, Map<String, Verdict> fit = const {}, bool hasVideo = false}) =>
    RecipeCardDto(
      slug: slug,
      kind: kind,
      title: slug,
      summary: '',
      minutes: minutes,
      servings: 2,
      difficulty: Difficulty.easy,
      fit: [
        for (final MapEntry(key: condition, value: verdict) in fit.entries)
          RecipeFitDto(
            condition: ConditionTagDto(slug: condition, name: condition, icon: '', color: ''),
            verdict: verdict,
            because: '',
          ),
      ],
      hasVideo: hasVideo,
      prepMinutes: 1,
      cookMinutes: 1,
      ingredientCount: 1,
    );

void main() {
  test('only a plain https page of YouTube is opened', () {
    for (final good in ['https://www.youtube.com/watch?v=x', 'https://youtu.be/x']) {
      expect(videoAddress(good), Uri.parse(good));
    }
    for (final bad in [
      null,
      '',
      'http:'
          '//www.youtube.com/watch?v=x',
      'https://www.youtube.com.evil.test/watch',
      'https://www.youtube.com@evil.test/watch',
      'https://www.youtube.com:8443/watch',
      'javascript:alert(1)',
      'tel:999',
      'https://evil.test/?u=https://www.youtube.com',
    ]) {
      expect(videoAddress(bad), isNull, reason: '$bad');
    }
  });

  group('articles', () {
    final posts = [
      _post('rice', tags: ['diabetes', 'rice'], day: '2026-11-02', minutes: 5),
      _post('oil', tags: ['oil'], day: '2026-11-03'),
      _post('fasting', tags: ['diabetes', 'ramadan'], minutes: 3),
    ];
    List<String> slugs(PostFilter filter) => [for (final post in narrowedPosts(posts, filter)) post.slug];

    test('are narrowed by words and topic and put in order', () {
      expect(slugs(allPosts), ['oil', 'rice', 'fasting']);
      expect(slugs((words: '', topic: 'diabetes', sort: PostSort.oldest)), ['fasting', 'rice']);
      expect(slugs((words: 'About RICE', topic: '', sort: PostSort.newest)), ['rice']);
      expect(slugs((words: '', topic: '', sort: PostSort.shortest)), ['oil', 'fasting', 'rice']);
      expect(slugs((words: '', topic: '', sort: PostSort.longest)).first, 'rice');
    });

    test('a topic is offered when two share it, with the number that match the words', () {
      expect(topicsOf(posts, ''), {'diabetes': 2});
      expect(topicsOf(posts, 'rice'), {'diabetes': 1});
      expect(topicName((key, [values]) => key == 'topics.oil' ? 'Oil' : key, 'oil'), 'Oil');
      expect(topicName((key, [values]) => key, 'new-topic'), 'new topic');
    });

    test('the lines are told apart, and an opening that repeats the excerpt is left out', () {
      final post = PostDto.read({
        ...fixture('post')! as Map<String, Object?>,
        'excerpt': 'Hello',
        'body': ['Hello', '## Part', '- point', 'text'],
      }, 'post');
      expect(linesOf(post), [(LineKind.heading, 'Part'), (LineKind.bullet, 'point'), (LineKind.text, 'text')]);
    });
  });

  group('recipes', () {
    final recipes = [
      _recipe('b', minutes: 30, fit: {'gout': Verdict.avoid, 'diabetes': Verdict.ok}),
      _recipe('a', minutes: 20, hasVideo: true, fit: {'gout': Verdict.limit}),
      _recipe('c', kind: RecipeKind.drink),
    ];
    List<String> slugs(RecipeFilter filter, [Set<String> mine = const {}]) => [for (final recipe in narrowedRecipes(recipes, filter, mine)) recipe.slug];

    test('are narrowed by kind, by words and to what suits the reader', () {
      expect(slugs(allRecipes), ['c', 'a', 'b']);
      expect(slugs((words: '', kind: RecipeKind.drink, isForMe: false, sort: RecipeSort.az)), ['c']);
      expect(slugs((words: '', kind: null, isForMe: true, sort: RecipeSort.az), {'gout'}), ['a', 'c']);
      expect(slugs((words: '', kind: null, isForMe: true, sort: RecipeSort.az), {'diabetes'}), ['a', 'b', 'c']);
      expect(slugs((words: '', kind: null, isForMe: false, sort: RecipeSort.video)).first, 'a');
    });

    test('the reader\'s own conditions come first, then the gravest', () {
      final fits = _recipe('x', fit: {'thyroid': Verdict.ok, 'gout': Verdict.avoid, 'diabetes': Verdict.recommended}).fit;
      expect(
        [
          for (final fit in fitsInOrder(fits, {'diabetes'})) fit.condition.slug,
        ],
        ['diabetes', 'gout', 'thyroid'],
      );
    });

    test('what the server sends can be read', () {
      expect(readList(fixture('recipes'), 'recipes', RecipeCardDto.read), isNotEmpty);
      expect(videoAddress(RecipeDto.read(fixture('recipe'), 'recipe').videoUrl), isNotNull);
      expect(ConditionDetailDto.read(fixture('condition'), 'condition').details.map((group) => group.kind), isNot(contains(DetailKind.unknown)));
    });
  });
}
