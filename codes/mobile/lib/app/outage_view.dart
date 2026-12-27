import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/outage.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/preferences.dart';

/// Opens what stands behind the line "no connection": the counter to the next try. It goes away by itself once the server answers.
void openOutage(BuildContext context, {required String away}) => unawaited(
  openSheet<void>(
    context,
    away: away,
    builder: (_) => const SingleChildScrollView(child: OutageView(isInSheet: true)),
  ),
);

/// The server does not answer, or this phone has no network: a round counter to the next try, what is wrong, how long it has lasted, and what
/// answers and what does not. It says nothing is lost, for that is what people fear.
class OutageView extends ConsumerStatefulWidget {
  const OutageView({this.isInSheet = false, super.key});

  final bool isInSheet;

  @override
  ConsumerState<OutageView> createState() => _OutageViewState();
}

class _OutageViewState extends ConsumerState<OutageView> {
  /// what was last known of it: it stands a moment longer under the good news
  Outage? _last;
  Timer? _leaving;

  static const _goodNews = Duration(milliseconds: 900);

  @override
  void dispose() {
    _leaving?.cancel();
    super.dispose();
  }

  void _onBack() {
    if (!widget.isInSheet) return;
    final navigator = Navigator.of(context);
    _leaving ??= Timer(_goodNews, () => mounted ? navigator.maybePop() : null);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(outageProvider, (_, outage) => outage == null ? _onBack() : null);
    final now = ref.watch(outageProvider);
    final outage = _last = now ?? _last;
    if (outage == null) return const SizedBox.shrink();
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final isBack = now == null;
    final kind = outage.hasNetwork ? 'server' : 'offline';
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xxl, Space.xl, Space.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Space.xl,
        children: [
          RoundCounter(
            state: isBack
                ? CounterState.done
                : outage.isAsking
                ? CounterState.checking
                : CounterState.waiting,
            until: outage.until,
            pause: outage.pause,
            glyph: outage.hasNetwork ? Glyphs.serverOff : Glyphs.lost,
            label: translate('outage.nextCheck'),
            checking: translate('outage.checking'),
          ),
          Semantics(
            liveRegion: true,
            child: Column(
              spacing: Space.sm,
              children: [
                Text(translate(isBack ? 'outage.back' : 'outage.$kind.title'), style: look.title, textAlign: TextAlign.center),
                if (!isBack)
                  Text(
                    translate('outage.$kind.why'),
                    style: look.body.copyWith(color: look.palette.mutedForeground),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
          if (!isBack) ...[
            _Facts(outage: outage),
            _Ways(outage: outage),
            WordKey(words: translate('outage.checkNow'), glyph: Glyphs.retry, isBusy: outage.isAsking, onPressed: ref.read(connectionProvider.notifier).askNow),
          ],
        ],
      ),
    );
  }
}

/// How long it has lasted, counted up by the second, and how often the app has asked.
class _Facts extends ConsumerStatefulWidget {
  const _Facts({required this.outage});

  final Outage outage;

  @override
  ConsumerState<_Facts> createState() => _FactsState();
}

class _FactsState extends ConsumerState<_Facts> {
  late final Timer _second = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _second;
  }

  @override
  void dispose() {
    _second.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final since = lasted(DateTime.now().difference(widget.outage.since), translate);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Space.xl,
      runSpacing: Space.sm,
      children: [
        SignedWords(glyph: Glyphs.timer, words: '${translate('outage.downFor')} $since'),
        SignedWords(
          glyph: Glyphs.retry,
          words: '${translate('outage.checks')} ${digits('${widget.outage.tries}', isBangla: ref.watch(languageProvider).isBangla)}',
        ),
      ],
    );
  }
}

/// The way to our server, step by step, and where it ends.
class _Ways extends ConsumerWidget {
  const _Ways({required this.outage});

  final Outage outage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.track, borderRadius: BorderRadius.circular(Corner.lg)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
        child: Column(
          children: [
            for (final (at, (glyph, name, isUp)) in [
              (Glyphs.phone, translate('outage.you'), outage.hasNetwork),
              (Glyphs.server, translate('outage.serverRow'), false),
            ].indexed) ...[
              if (at > 0) const Hairline(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                child: Ends(
                  start: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      Glyph(glyph, size: 18, color: look.palette.mutedForeground, growsWithText: true),
                      Flexible(child: Text(name, style: look.strong)),
                    ],
                  ),
                  end: SignedWords(
                    glyph: isUp ? Glyphs.check : Glyphs.warning,
                    words: translate(isUp ? 'outage.answering' : 'outage.notAnswering'),
                    color: isUp ? look.palette.recommendedInk : look.palette.avoidInk,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
