import 'package:material_ui/material_ui.dart';
import 'package:pathya/debug/parts.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

String resultOf(Call call) => call.failure.isEmpty ? '${call.status}' : '${call.status == 0 ? '' : '${call.status} · '}${call.failure}';

/// One call in the list.
class CallLine extends StatelessWidget {
  const CallLine({required this.call, required this.onOpened, super.key});

  final Call call;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final time = call.at.toIso8601String().substring(11, 19);
    final id = call.requestId.length < 8 ? '' : ' · ${call.requestId.substring(0, 8)}';
    return Press(
      onPressed: onOpened,
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.pane, borderRadius: BorderRadius.circular(Corner.lg)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${call.method} ${call.path}', style: look.strong),
              Text(
                '${resultOf(call)} · ${call.took.inMilliseconds} ms · $time$id',
                style: look.small.copyWith(color: call.hasFailed ? look.palette.avoidInk : look.palette.recommendedInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything about one call: facts, curl, headers and the answer.
class CallPage extends StatelessWidget {
  const CallPage({required this.call, required this.showsHealth, required this.onBack, super.key});

  final Call call;
  final bool showsHealth;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final facts = linesOf({
      'result': resultOf(call),
      'time': '${call.took.inMilliseconds} ms',
      'at': call.at.toIso8601String(),
      'request id': call.requestId.isEmpty ? 'none' : call.requestId,
      'answer size': '${(call.answer.length / 1024).toStringAsFixed(1)} KB',
    });
    final curl = curlOf(call);
    final sent = shownBody(call, showsHealth: showsHealth);
    final headers = linesOf(shownHeaders(call.got));
    final answer = shownAnswer(call, showsHealth: showsHealth);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
      children: [
        Row(
          spacing: Space.md,
          children: [
            RoundKey(glyph: Glyphs.back, label: 'Back to the list', onPressed: onBack),
            Expanded(child: Text('${call.method} ${call.path}', style: look.title)),
          ],
        ),
        for (final part in [
          Code(title: 'Facts', text: facts),
          CopyKey(label: 'Copy the curl', text: () => curl),
          CopyKey(label: 'Copy everything', text: () => [facts, curl, sent, headers, answer].where((part) => part.isNotEmpty).join('\n\n')),
          Code(title: 'curl', text: curl),
          if (sent.isNotEmpty) Code(title: 'Sent', text: sent),
          Code(title: 'Answer headers', text: headers),
          Code(title: 'Answer', text: answer),
        ])
          Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: part,
          ),
      ],
    );
  }
}
