import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable "now", so tests and demos can pin the date.
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) => DateTime.now);
