import 'dart:math';

final _random = Random.secure();

/// A new id for something the app makes: a run, a workout, a command, a set or an
/// exercise. 128 random bits as hex, so two devices never make the same one.
String newId() {
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}
