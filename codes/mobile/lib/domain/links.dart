const _videoHosts = {'www.youtube.com', 'youtube.com', 'm.youtube.com', 'youtu.be'};

/// Where a picture lies on [server], or null for anything but a plain path: "@other.example/x" behind the server's name would lead to another host.
String? pictureAddress(String server, String? path) => path != null && _path.hasMatch(path) ? '$server$path' : null;

final _path = RegExp(r'^/[A-Za-z0-9][A-Za-z0-9._~/%-]*(\?[A-Za-z0-9._~=&%-]*)?$');

/// The address of a cooking video, or null for anything that is not a plain https page of YouTube: nothing the server sends opens another door.
Uri? videoAddress(String? written) {
  final address = written == null ? null : Uri.tryParse(written);
  if (address == null || address.scheme != 'https' || address.userInfo.isNotEmpty || address.port != 443) return null;
  return _videoHosts.contains(address.host) ? address : null;
}
