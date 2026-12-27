import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secrets.dart';

Secrets openSecrets() => _DeviceSecrets();

/// The Keychain and the Android Keystore. Nothing of it goes into a backup of the phone.
class _DeviceSecrets implements Secrets {
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  @override
  bool get safe => true;

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String? value, {bool remember = false}) =>
      value == null ? _storage.delete(key: name) : _storage.write(key: name, value: value);

  @override
  Future<bool> remembers(String name) async => true;
}
