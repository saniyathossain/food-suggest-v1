import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/read/post_row.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/articles.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every article, narrowed by words and by topic, on the phone.
class PostsPage extends ConsumerStatefulWidget {
  const PostsPage({super.key});

  @override
  ConsumerState<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends ConsumerState<PostsPage> {
  final _typed = TextEditingController();
  PostFilter _filter = allPosts;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _narrow({String? words, String? topic, PostSort? sort}) =>
      setState(() => _filter = (words: words ?? _filter.words, topic: topic ?? _filter.topic, sort: sort ?? _filter.sort));

  void _reset() {
    _typed.clear();
    _narrow(words: '', topic: '');
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final found = ref.watch(postsProvider);
    final all = found.shown;
    final shown = all == null ? null : narrowedPosts(all, _filter);
    return SubPage(
      screen: AppScreen.readValue,
      title: translate('blog.title'),
      note: translate('blog.lead'),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(postsProvider.future)),
      slivers: [
        if (all != null) SliverToBoxAdapter(child: _controls(all)),
        switch (shown) {
          null when found.isLoading => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          ),
          null => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(postsProvider)),
          ),
          [] => SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.nothing, words: translate('journey.empty.articlesTitle'), action: translate('list.reset'), onAction: _reset),
          ),
          _ => SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const Hairline(),
              itemBuilder: (_, index) => PostRow(post: shown[index]),
            ),
          ),
        },
      ],
    );
  }

  Widget _controls(List<PostCardDto> all) {
    final translate = ref.watch(translateProvider);
    final isBangla = Look.of(context).language.isBangla;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Field(
            controller: _typed,
            hint: translate('list.articleSearch'),
            glyph: Glyphs.search,
            clearLabel: translate('list.clearSearch'),
            onChanged: (words) => _narrow(words: words),
          ),
        ),
        Strip(
          children: [
            for (final MapEntry(key: topic, value: count) in topicsOf(all, _filter.words).entries)
              StripPick(
                words: '${topicName(translate, topic)} ${digits('$count', isBangla: isBangla)}',
                isOn: _filter.topic == topic,
                onPressed: () => _narrow(topic: _filter.topic == topic ? '' : topic),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: PickRow(
            name: translate('list.sort'),
            options: {for (final sort in PostSort.values) sort: translate('list.sorts.${sort.name}')},
            chosen: _filter.sort,
            onChosen: (sort) => _narrow(sort: sort),
          ),
        ),
      ],
    );
  }

  static Iterable<RRect> _rows(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 46, Corner.full);
    for (var at = 0; at < 4; at += 1) {
      yield bone(Space.lg + at * 98, 58, 90, 34, Corner.full);
    }
    for (var top = 166.0; top < size.height; top += 112) {
      yield bone(Space.lg, top, width * 0.6, 15, Corner.sm);
      yield bone(Space.lg, top + 28, width * 0.66, 11, Corner.sm);
      yield bone(Space.lg, top + 48, width * 0.5, 11, Corner.sm);
      yield bone(Space.lg + width - 84, top, 84, 84, Corner.lg);
    }
  }
}
