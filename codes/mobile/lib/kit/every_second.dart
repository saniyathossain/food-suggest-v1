import 'dart:async';

import 'package:flutter/widgets.dart';

/// Builds its child anew every second while [isOn], and rests otherwise.
class EverySecond extends StatefulWidget {
  const EverySecond({required this.builder, this.isOn = true, super.key});

  final bool isOn;
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<EverySecond> createState() => _EverySecondState();
}

class _EverySecondState extends State<EverySecond> {
  Timer? _second;

  void _set() {
    _second?.cancel();
    _second = widget.isOn ? Timer.periodic(const Duration(seconds: 1), (_) => setState(() {})) : null;
  }

  @override
  void initState() {
    super.initState();
    _set();
  }

  @override
  void didUpdateWidget(EverySecond old) {
    super.didUpdateWidget(old);
    if (old.isOn != widget.isOn) _set();
  }

  @override
  void dispose() {
    _second?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
