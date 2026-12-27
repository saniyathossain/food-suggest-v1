import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/outage_view.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/preferences.dart';

/// A page with nothing to show: a sign, one sentence, and what can be done about it.
class Said extends StatelessWidget {
  const Said({required this.glyph, required this.words, this.actionGlyph, this.action = '', this.onAction, this.note = '', super.key});

  final String glyph;
  final String words;
  final String? actionGlyph;
  final String action;
  final VoidCallback? onAction;
  final String note;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.lg,
          children: [
            Glyph(glyph, size: 40, color: palette.faintForeground),
            Text(words, style: look.body, textAlign: TextAlign.center),
            if (onAction != null) WordKey(words: action, glyph: actionGlyph, onPressed: onAction!),
            if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: palette.faintForeground)),
          ],
        ),
      ),
    );
  }
}

/// Says what went wrong in the server's words or our own, with the start of the request id when there was an answer. While the server does not
/// answer at all, a whole page counts down to the next try instead.
class Failed extends ConsumerWidget {
  const Failed({required this.error, required this.onRetry, this.isInPane = false, super.key});

  final Object? error;
  final VoidCallback onRetry;

  /// it is one part of a page, not the whole of it: then it stays small
  final bool isInPane;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOut = error is ApiError && (error! as ApiError).isOffline && ref.watch(outageProvider.select((outage) => outage != null));
    if (isOut && !isInPane) return const OutageView();
    final translate = ref.watch(translateProvider);
    final (said, id) = switch (error) {
      ApiError(:final message, :final requestId) when message.isNotEmpty => (message, requestId),
      ApiError(:final requestId) => (translate('common.error'), requestId),
      _ => (translate('common.error'), ''),
    };
    return Said(
      glyph: Glyphs.lost,
      words: said,
      actionGlyph: Glyphs.retry,
      action: translate('common.retry'),
      onAction: onRetry,
      note: id.length >= 8 ? id.substring(0, 8) : '',
    );
  }
}
