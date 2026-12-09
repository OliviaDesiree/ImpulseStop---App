import 'dart:math';

final Random _random = Random();

/// Generates a short, locally-unique id. Good enough for on-device records;
/// avoids pulling in a uuid package.
String newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final salt = _random.nextInt(1 << 30).toRadixString(36).padLeft(7, '0');
  return '$time$salt';
}
