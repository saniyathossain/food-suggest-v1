import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/notices.dart';
import 'package:pathya/state/preferences.dart';

/// One quiet line above the bottom edge: no connection, a word from us, a new version. It grows in and out, and takes no room while there is nothing.
class Notices extends ConsumerWidget {
  const Notices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final notice = ref.watch(noticeProvider);
    final (glyph, words) = switch (notice) {
      null => ('', ''),
      (kind: NoticeKind.offline, words: _, about: _) => (Glyphs.lost, translate('app.lastSeen')),
      (kind: NoticeKind.ended, words: _, about: _) => (Glyphs.person, translate('app.ended')),
      (kind: NoticeKind.deleted, words: _, about: _) => (Glyphs.check, translate('app.account.deleted')),
      (kind: NoticeKind.refused, :final words, :final about) => (Glyphs.warning, translate('app.meals.refused', {'name': about, 'why': words})),
      (kind: NoticeKind.closed, words: _, about: _) => (Glyphs.warning, translate('app.rooted.closed')),
      (kind: NoticeKind.rooted, words: _, about: _) => (Glyphs.warning, translate('app.rooted.warn')),
      (kind: NoticeKind.fromServer, :final words, about: _) => (Glyphs.news, words),
      (kind: NoticeKind.newer, :final words, about: _) => (
        Glyphs.news,
        translate('app.newer', {'version': digits(words, isBangla: ref.watch(languageProvider).isBangla)}),
      ),
    };
    return AnimatedSwitcher(
      duration: paceOf(context, Pace.base),
      transitionBuilder: (line, shown) => FadeTransition(
        opacity: shown,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(shown),
          child: line,
        ),
      ),
      child: notice == null
          ? const SizedBox(width: double.infinity)
          : _Line(
              key: ValueKey(notice),
              glyph: glyph,
              words: words,
              close: notice.kind == NoticeKind.offline ? '' : translate('kit.dialog.close'),
              onClosed: ref.read(noticeProvider.notifier).putAway,
            ),
    );
  }
}

/// As much room at the end of a page as the notice takes that floats over it, so that it never lies on the last key.
class NoticeRoom extends StatelessWidget {
  const NoticeRoom({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: Space.lg),
    child: Visibility(visible: false, maintainState: true, maintainAnimation: true, maintainSize: true, child: Notices()),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.glyph, required this.words, required this.close, required this.onClosed, super.key});

  final String glyph;
  final String words;

  /// what the cross says; without it the line cannot be put away
  final String close;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.popover,
          borderRadius: BorderRadius.circular(Corner.lg),
          border: Border.all(color: palette.border),
        ),
        child: Padding(
          padding: EdgeInsets.only(left: Space.lg, right: close.isEmpty ? Space.lg : 0),
          child: Row(
            spacing: 10,
            children: [
              Glyph(glyph, size: 18, color: palette.mutedForeground, growsWithText: true),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(words, style: look.small),
                ),
              ),
              if (close.isNotEmpty)
                Press(
                  label: close,
                  onPressed: onClosed,
                  child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.close, size: 16, color: palette.mutedForeground)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
