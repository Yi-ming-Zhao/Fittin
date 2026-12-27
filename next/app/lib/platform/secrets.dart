/// Where a secret is kept: the key of the service the lifter connected. A phone has a safe
/// place for it. A browser has none, so there a secret lasts until the page is closed,
/// unless the lifter says that this device may remember it.
library;

import 'secrets_native.dart' if (dart.library.js_interop) 'secrets_web.dart' as impl;

abstract interface class Secrets {
  /// The device keeps secrets safely by itself. Otherwise the lifter is asked.
  bool get safe;

  Future<String?> read(String name);

  /// Keeps [value], or forgets it when null. [remember]: also after the page is closed;
  /// a phone always does.
  Future<void> write(String name, String? value, {bool remember = false});

  /// Whether [name] is still there after the page is closed.
  Future<bool> remembers(String name);
}

/// In memory only: a preview, and tests.
class MemorySecrets implements Secrets {
  MemorySecrets({this.safe = false});

  final _values = <String, String>{};
  final _remembered = <String>{};

  @override
  final bool safe;

  @override
  Future<String?> read(String name) async => _values[name];

  @override
  Future<void> write(String name, String? value, {bool remember = false}) async {
    _remembered.remove(name);
    if (value == null) {
      _values.remove(name);
      return;
    }
    _values[name] = value;
    if (remember) _remembered.add(name);
  }

  @override
  Future<bool> remembers(String name) async => safe || _remembered.contains(name);
}

/// The secrets of this device. Tests put their own here.
Secrets secrets = impl.openSecrets();
