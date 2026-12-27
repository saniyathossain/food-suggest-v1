import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// Where a piece of advice comes from: "WHO: Healthy diet, 2020". Nothing without a source.
class SourceLine extends StatelessWidget {
  const SourceLine(this.source, {super.key});

  final SourceDto? source;

  @override
  Widget build(BuildContext context) => switch (source) {
    null => const SizedBox.shrink(),
    final SourceDto known => SignedWords(glyph: Glyphs.source, words: '${known.publisher}: ${known.title}'),
  };
}

/// All the sources of a page: the first few, the rest behind a press.
class SourceList extends ConsumerStatefulWidget {
  const SourceList({required this.sources, super.key});

  final List<SourceDto> sources;

  static const _shown = 3;

  @override
  ConsumerState<SourceList> createState() => _SourceListState();
}

class _SourceListState extends ConsumerState<SourceList> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final sources = widget.sources;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.sm,
      children: [
        for (final source in _isOpen ? sources : sources.take(SourceList._shown)) SourceLine(source),
        if (sources.length > SourceList._shown)
          Press(
            onPressed: () => setState(() => _isOpen = !_isOpen),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: Text(
                translate(_isOpen ? 'sources.showFewer' : 'sources.showAll', {'n': sources.length}),
                style: look.small.copyWith(color: look.palette.primary),
              ),
            ),
          ),
      ],
    );
  }
}
