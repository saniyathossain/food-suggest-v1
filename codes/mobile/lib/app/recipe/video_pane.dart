import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/opener.dart';
import 'package:pathya/state/preferences.dart';

/// The dish being cooked, on YouTube: it opens there and nothing of it is loaded here, so nobody is followed for reading a recipe.
class VideoPane extends ConsumerStatefulWidget {
  const VideoPane({required this.address, required this.channel, super.key});

  final Uri address;
  final String channel;

  @override
  ConsumerState<VideoPane> createState() => _VideoPaneState();
}

class _VideoPaneState extends ConsumerState<VideoPane> {
  bool _hasFailed = false;

  Future<void> _open() async {
    final isOpen = await ref.read(openerProvider).open(widget.address);
    if (mounted) setState(() => _hasFailed = !isOpen);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('video.label'),
      glyph: Glyphs.video,
      lead: widget.channel.isEmpty ? '' : translate('video.by', {'channel': widget.channel}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          WordKey(words: translate('video.openOn'), glyph: Glyphs.video, kind: KeyKind.soft, onPressed: _open),
          if (_hasFailed)
            Semantics(
              liveRegion: true,
              child: Text(translate('app.video.failed'), style: look.small.copyWith(color: look.palette.avoidInk)),
            ),
          Text(translate('video.note'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}
