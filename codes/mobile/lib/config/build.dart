import 'package:pathya/domain/server_address.dart';

enum Variant { debug, production }

/// What was settled when the app was built (config/debug.json or production.json, given to the build by tools/variant.mjs). Nothing here is secret.
class Build {
  const Build({required this.variant, required this.server, required this.version});

  /// Read once, at the start. An address the variant may not use stops the app there and not at the first call.
  factory Build.read() {
    const isDebug = String.fromEnvironment('VARIANT') == 'debug';
    const given = String.fromEnvironment('SERVER');
    final server = cleanAddress(given, allowsPlain: isDebug);
    if (server == null) throw StateError('SERVER is not an address this build may use: "$given"');
    return Build(variant: isDebug ? Variant.debug : Variant.production, server: server, version: const String.fromEnvironment('VERSION'));
  }

  final Variant variant;
  final String server;
  final String version;

  bool get isDebug => variant == Variant.debug;
}
