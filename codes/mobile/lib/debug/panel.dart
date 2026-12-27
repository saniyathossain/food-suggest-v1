import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/debug/app_page.dart';
import 'package:pathya/debug/call_page.dart';
import 'package:pathya/debug/parts.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/speed_page.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/logger.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/server.dart';

/// Read by tools/check-bundle.mjs: it must be in a debug build and never in the other.
const debugTitle = 'Pathya debug tools';

enum _Tab {
  calls('Calls'),
  failed('Failed'),
  speed('Speed'),
  logs('Logs'),
  app('App');

  const _Tab(this.label);

  final String label;
}

class DebugPanel extends ConsumerStatefulWidget {
  const DebugPanel({
    required this.calls,
    required this.speed,
    required this.onRun,
    required this.onClose,
    required this.onHide,
    this.opensSpeed = false,
    super.key,
  });

  final CallStore calls;
  final SpeedWatch speed;

  /// the speed test, which needs the panel out of its way
  final VoidCallback onRun;
  final VoidCallback onClose;
  final VoidCallback onHide;
  final bool opensSpeed;

  @override
  ConsumerState<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends ConsumerState<DebugPanel> {
  final _find = TextEditingController();
  late _Tab _tab = widget.opensSpeed ? _Tab.speed : _Tab.calls;
  Call? _opened;
  bool _showsHealth = false;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  void _clear() {
    widget.calls.clear();
    widget.speed.keep({});
    widget.speed.frames.clear();
    ref.read(loggerProvider).clear();
  }

  bool _isWanted(String text) => text.toLowerCase().contains(_find.text.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    final logger = ref.watch(loggerProvider);
    return Material(
      color: Look.of(context).palette.background,
      child: Padding(
        padding: EdgeInsets.only(top: edges.top, bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.calls, widget.speed, logger]),
          builder: (context, _) => switch (_opened) {
            final Call call => CallPage(call: call, showsHealth: _showsHealth, onBack: () => setState(() => _opened = null)),
            null => Column(
              children: [
                _head(context),
                Expanded(child: _body(logger)),
              ],
            ),
          },
        ),
      ),
    );
  }

  Widget _head(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.md),
    child: Column(
      spacing: Space.md,
      children: [
        Row(
          spacing: Space.sm,
          children: [
            Expanded(child: Text(debugTitle, style: Look.of(context).title)),
            RoundKey(glyph: Glyphs.remove, label: 'Clear calls, logs and frames', onPressed: _clear),
            RoundKey(glyph: Glyphs.close, label: 'Close', onPressed: widget.onClose),
          ],
        ),
        Choices(options: {for (final tab in _Tab.values) tab: tab.label}, chosen: _tab, onChosen: (tab) => setState(() => _tab = tab)),
        if (_tab != _Tab.app && _tab != _Tab.speed)
          Field(
            controller: _find,
            glyph: Glyphs.search,
            clearLabel: 'Clear',
            hint: _tab == _Tab.logs ? 'Text in a line' : 'Path, result or request id',
            onChanged: (_) => setState(() {}),
          ),
      ],
    ),
  );

  Widget _body(Logger logger) {
    if (_tab == _Tab.app) {
      return AppPage(showsHealth: _showsHealth, onShowsHealth: (shows) => setState(() => _showsHealth = shows), onHide: widget.onHide);
    }
    if (_tab == _Tab.speed) return SpeedPage(speed: widget.speed, calls: widget.calls, onRun: widget.onRun);
    if (_tab == _Tab.logs) {
      return _Logs(
        lines: [
          for (final line in logger.lines)
            if (_isWanted('$line')) line,
        ],
      );
    }
    final calls = [
      for (final call in widget.calls.calls)
        if ((_tab == _Tab.calls || call.hasFailed) && _isWanted('${call.method} ${call.path} ${resultOf(call)} ${call.requestId}')) call,
    ];
    if (calls.isEmpty) return const _Nothing();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxl),
      itemCount: calls.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
      itemBuilder: (_, index) => CallLine(call: calls[index], onOpened: () => setState(() => _opened = calls[index])),
    );
  }
}

class _Logs extends StatelessWidget {
  const _Logs({required this.lines});

  final List<LogLine> lines;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const _Nothing();
    final code = codeStyle(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxl),
      itemCount: lines.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
      itemBuilder: (context, index) {
        if (index == 0) return CopyKey(label: 'Copy these lines', text: () => lines.join('\n'));
        final line = lines[index - 1];
        return SelectableText('$line', style: line.level == LogLevel.info ? code : code.copyWith(color: Look.of(context).palette.avoidInk));
      },
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) => Center(child: Text('Nothing here yet.', style: Look.of(context).body));
}
