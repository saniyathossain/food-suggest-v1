import 'package:pathya/domain/search.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';

enum LineKind { text, heading, bullet }

/// The lines of an article by what they are: "## " begins a subheading, "- " a point. The opening paragraph is left out when it only repeats the
/// excerpt, which stands above it already.
List<(LineKind, String)> linesOf(PostDto post) => [
  for (final line in post.body.firstOrNull == post.excerpt ? post.body.skip(1) : post.body)
    if (line.startsWith('## '))
      (LineKind.heading, line.substring(3))
    else if (line.startsWith('- '))
      (LineKind.bullet, line.substring(2))
    else
      (LineKind.text, line),
];

enum PostSort { newest, oldest, shortest, longest }

/// What the list of articles is narrowed to.
typedef PostFilter = ({String words, String topic, PostSort sort});

const PostFilter allPosts = (words: '', topic: '', sort: PostSort.newest);

List<PostCardDto> narrowedPosts(List<PostCardDto> posts, PostFilter filter) => [
  for (final post in posts)
    if ((filter.topic.isEmpty || post.tags.contains(filter.topic)) && isAbout('${post.title} ${post.excerpt}', filter.words)) post,
]..sort(_orders[filter.sort]);

final Map<PostSort, int Function(PostCardDto, PostCardDto)> _orders = {
  PostSort.newest: (one, other) => other.publishedOn.compareTo(one.publishedOn),
  PostSort.oldest: (one, other) => one.publishedOn.compareTo(other.publishedOn),
  PostSort.shortest: (one, other) => one.readingMinutes.compareTo(other.readingMinutes),
  PostSort.longest: (one, other) => other.readingMinutes.compareTo(one.readingMinutes),
};

/// The topics at least two articles share, with how many of those that match the [words] have each, the largest first.
Map<String, int> topicsOf(List<PostCardDto> posts, String words) {
  final all = <String, int>{};
  final now = <String, int>{};
  for (final post in posts) {
    final isShown = isAbout('${post.title} ${post.excerpt}', words);
    for (final topic in post.tags) {
      all[topic] = (all[topic] ?? 0) + 1;
      if (isShown) now[topic] = (now[topic] ?? 0) + 1;
    }
  }
  final shared = [
    for (final MapEntry(key: topic, value: count) in all.entries)
      if (count > 1) topic,
  ]..sort((one, other) => all[other]!.compareTo(all[one]!));
  return {for (final topic in shared) topic: now[topic] ?? 0};
}

/// A topic is a short English word in the database; one that is not in the language files yet shows as it is.
String topicName(Translate translate, String topic) {
  final name = translate('topics.$topic');
  return name == 'topics.$topic' ? topic.replaceAll('-', ' ') : name;
}
