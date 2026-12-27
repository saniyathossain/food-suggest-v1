import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The places of the tab bar, in its order.
enum AppTab { today, plan, foods, recipes, more }

class TabKeeper extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.today;

  void open(AppTab tab) => state = tab;
}

final tabProvider = NotifierProvider<TabKeeper, AppTab>(TabKeeper.new);
