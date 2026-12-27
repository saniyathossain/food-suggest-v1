import 'dart:convert';
import 'dart:io';

/// What is no secret and belongs to this phone, not to an account: the language, light or dark, and the dishes somebody puts together. One small
/// file, read before the first page is drawn.
class Notes {
  Notes(this._file) : _known = _read(_file);

  final File _file;
  final Map<String, String> _known;

  static Map<String, String> _read(File file) {
    try {
      final json = jsonDecode(file.readAsStringSync());
      return {
        if (json is Map<String, Object?>)
          for (final MapEntry(:key, :value) in json.entries)
            if (value is String) key: value,
      };
    } on FileSystemException {
      return {};
    } on FormatException {
      return {};
    }
  }

  String? operator [](String name) => _known[name];

  void operator []=(String name, String value) {
    if (_known[name] == value) return;
    _known[name] = value;
    try {
      _file.parent.createSync(recursive: true);
      _file.writeAsStringSync(jsonEncode(_known));
    } on FileSystemException {
      return;
    }
  }
}
