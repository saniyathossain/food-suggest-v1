import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/today/my_today.dart';
import 'package:pathya/app/today/visitor_today.dart';
import 'package:pathya/state/session.dart';

/// The first tab: the day of the person signed in, or what the app has for anybody.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(sessionProvider.select((session) => session != null)) ? const MyToday() : const VisitorToday();
}
