import 'dart:io';

/// What every connection of the app is held to, the pictures' too: Flutter itself sets no end to waiting for a server that does not pick up.
class Limits extends HttpOverrides {
  static void set() => HttpOverrides.global = Limits();

  @override
  HttpClient createHttpClient(SecurityContext? context) => super.createHttpClient(context)
    ..connectionTimeout = const Duration(seconds: 10)
    ..idleTimeout = const Duration(seconds: 15)
    ..maxConnectionsPerHost = 6;
}
