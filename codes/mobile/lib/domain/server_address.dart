/// Which server addresses a person may type, in the debug build only. Plain http reaches this machine or a private address, nothing else.
const _ownMachine = {'localhost', '127.0.0.1', '10.0.2.2'};
final _address = RegExp(r'^(?:(https?)://)?([a-z0-9](?:[a-z0-9.-]*[a-z0-9])?)(:\d{1,5})?/?$');
final _private = RegExp(r'^(?:10\.\d+|192\.168|172\.(?:1[6-9]|2\d|3[01]))\.\d+\.\d+$');
final _fourNumbers = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$');

bool _isOnWifi(String host) {
  if (host.endsWith('.local')) return true;
  return _fourNumbers.hasMatch(host) && host.split('.').every((part) => int.parse(part) <= 255) && _private.hasMatch(host);
}

/// The address made whole ("192.168.0.5:8110" gets its http://), or null when it may not be used.
String? cleanAddress(String typed, {required bool allowsPlain}) {
  final found = _address.firstMatch(typed.trim().toLowerCase());
  if (found == null) return null;
  final host = found[2]!;
  final isNear = _ownMachine.contains(host) || _isOnWifi(host);
  final scheme = found[1] ?? (isNear && allowsPlain ? 'http' : 'https');
  if (scheme == 'http' && !(isNear && allowsPlain)) return null;
  return '$scheme://$host${found[3] ?? ''}';
}
