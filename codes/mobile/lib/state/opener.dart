import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/infra/opener.dart';

final openerProvider = Provider<Opener>((ref) => const PhoneOpener());
