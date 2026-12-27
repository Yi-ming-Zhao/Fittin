// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AccountOwner {
  const AccountOwner({
    required this.id,
    required this.email,
  });

  static AccountOwner deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AccountOwner(
      id: deserializer.deserializeString(),
      email: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AccountOwner bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AccountOwner.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String email;

  AccountOwner copyWith({
    String? id,
    String? email,
  }) {
    return AccountOwner(
      id: id ?? this.id,
      email: email ?? this.email,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(email);
    serializer.decreaseContainerDepth();
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AccountOwner
      && id == other.id
      && email == other.email;
  }

  @override
  int get hashCode => Object.hash(
        id,
        email,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'email: $email'
        ')';
      return true;
    }());

    return fullString ?? 'AccountOwner';
  }
}
