import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/read/post_row.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/articles.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// One article. Its name, how it begins and its picture stand at once, for the list knew them.
class PostPage extends ConsumerWidget {
  const PostPage({required this.post, super.key});

  final PostCardDto post;

  static const _more = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final asked = postProvider(post.slug);
    final found = ref.watch(asked);
    final known = found.shown;
    final others = [
      for (final other in ref.watch(postsProvider).shown ?? const <PostCardDto>[])
        if (other.slug != post.slug) other,
    ].take(_more).toList();
    return SubPage(
      screen: AppScreen.article,
      title: known?.title ?? post.title,
      note: [
        readingTime(translate, post.readingMinutes, isBangla: look.language.isBangla),
        // the day it came out, without the hour some answers carry
        dayAndMonth(translate, post.publishedOn.split('T').first),
      ].join(' · '),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        SliverToBoxAdapter(child: _opening(look, known)),
        if (known != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            sliver: SliverList.list(children: [for (final (kind, words) in linesOf(known)) _line(look, kind, words)]),
          )
        else if (found.hasError && !found.isLoading)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else
          SliverToBoxAdapter(
            child: SizedBox(
              height: 640,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
        if (known != null)
          SliverList.list(
            children: [
              const SizedBox(height: Space.xl),
              if (known.sources.isNotEmpty)
                Pane(
                  title: translate('blog.sources'),
                  glyph: Glyphs.source,
                  child: SourceList(sources: known.sources),
                ),
              const Fineprint(),
              if (others.isNotEmpty) PartTitle(translate('blog.more'), glyph: Glyphs.news),
              for (final (at, other) in others.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  child: Column(
                    children: [
                      if (at > 0) const Hairline(),
                      PostRow(post: other),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _opening(Look look, PostDto? known) {
    final image = known?.image ?? post.image;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          if (image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(Corner.pane),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Picture(key: ValueKey(image), path: image),
              ),
            ),
          Text(known?.excerpt ?? post.excerpt, style: look.body.copyWith(fontSize: 18)),
        ],
      ),
    );
  }

  static Widget _line(Look look, LineKind kind, String words) => switch (kind) {
    LineKind.heading => Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.sm),
      child: Semantics(header: true, child: Text(words, style: look.title)),
    ),
    LineKind.bullet => Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Points([words]),
    ),
    LineKind.text => Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Text(words, style: look.body),
    ),
  };

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    for (var part = 0; part < 3; part += 1) {
      final top = part * 190.0;
      yield bone(Space.lg, top, width * 0.5, 20, Corner.sm);
      for (var line = 0; line < 5; line += 1) {
        yield bone(Space.lg, top + 40 + line * 26, width * (line == 4 ? 0.6 : 1), 13, Corner.sm);
      }
    }
  }
}
