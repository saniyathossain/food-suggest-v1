import 'dart:io';

/// Whether this phone has any network at all, told from its own addresses: nothing is sent, and no permission is needed.
Future<bool> hasNetwork() async {
  try {
    final ways = await NetworkInterface.list(includeLoopback: false, includeLinkLocal: false);
    return ways.isNotEmpty;
  } on SocketException {
    return true; // not known: then the server is the one to name
  }
}
