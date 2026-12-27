import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/debug/frames.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/state/tab.dart';

/// Opens every page in turn, waits for it, and scrolls it down and back as a thumb would, counting the frames of each.
Future<void> runSpeedTest(WidgetRef ref, SpeedWatch speed, BuildContext app) async {
  final tabs = ref.read(tabProvider.notifier);
  final before = ref.read(tabProvider);
  final pages = <String, FrameCount>{};
  for (final tab in AppTab.values) {
    speed.frames.clear();
    tabs.open(tab);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!app.mounted) return;
    final page = _pageIn(app);
    for (final to in page == null ? const <double>[] : [0.5, 1.0, 0.0]) {
      if (!page!.mounted) break;
      final position = page.position;
      final far = position.maxScrollExtent.clamp(0, 6000) * to;
      if ((far - position.pixels).abs() > 1) await position.animateTo(far.toDouble(), duration: const Duration(milliseconds: 1100), curve: Curves.easeInOut);
    }
    // the engine tells of frames in lots, up to a second later
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    pages[tab.name] = speed.frames.count;
  }
  tabs.open(before);
  speed.keep(pages);
}

/// the page that scrolls up and down among what is on the screen
ScrollableState? _pageIn(BuildContext app) {
  ScrollableState? found;
  void look(Element element) {
    if (found != null) return;
    if (element is StatefulElement) {
      if (element.state case final ScrollableState state when axisDirectionToAxis(state.axisDirection) == Axis.vertical) {
        found = state;
        return;
      }
    }
    element.debugVisitOnstageChildren(look);
  }

  app.visitChildElements(look);
  return found;
}
