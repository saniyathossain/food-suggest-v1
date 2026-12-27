import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/read/post_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// "6 min read"
String readingTime(Translate translate, num minutes, {required bool isBangla}) => '${digits('$minutes', isBangla: isBangla)} ${translate('blog.read')}';

/// An article in a list: its name, how it begins, how long it takes, and its picture.
class PostRow extends ConsumerWidget {
  const PostRow({required this.post, super.key});

  final PostCardDto post;

  static const double _picture = 84;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Press(
      ink: InkRoom.inset,
      onPressed: () => openPage(context, PostPage(post: post)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.lg,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xs,
                children: [
                  Text(post.title, style: look.strong),
                  Text(
                    post.excerpt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: look.small.copyWith(color: look.palette.mutedForeground),
                  ),
                  Text(readingTime(translate, post.readingMinutes, isBangla: look.language.isBangla), style: look.small),
                ],
              ),
            ),
            if (post.image case final String image)
              ClipRRect(
                borderRadius: BorderRadius.circular(Corner.lg),
                child: SizedBox.square(
                  dimension: _picture,
                  child: Picture(path: image),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
