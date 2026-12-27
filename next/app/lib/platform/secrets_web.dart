import 'package:web/web.dart' as web;

import 'secrets.dart';

Secrets openSecrets() => _PageSecrets();

class _PageSecrets extends MemorySecrets {
  static String _key(String name) => 'fittin.secret.$name';

  @override
  Future<String?> read(String name) async {
    final value = await super.read(name);
    if (value != null) return value;
    try {
      return web.window.localStorage.getItem(_key(name));
    } on Object {
      // Blocked storage.
      return null;
    }
  }

  @override
  Future<void> write(String name, String? value, {bool remember = false}) async {
    await super.write(name, value, remember: remember);
    try {
      if (value != null && remember) {
        web.window.localStorage.setItem(_key(name), value);
      } else {
        web.window.localStorage.removeItem(_key(name));
      }
    } on Object {
      // It lasts until the page is closed.
    }
  }

  @override
  Future<bool> remembers(String name) async {
    try {
      return web.window.localStorage.getItem(_key(name)) != null;
    } on Object {
      return false;
    }
  }
}
