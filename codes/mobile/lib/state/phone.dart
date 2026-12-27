import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/infra/phone.dart';

/// Given by main: what is kept on this phone, already open.
final phoneProvider = Provider<Phone>((ref) => throw StateError('main opens the phone'));
