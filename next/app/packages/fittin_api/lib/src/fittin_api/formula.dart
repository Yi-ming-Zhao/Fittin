// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Formula {
  const Formula();

  void serialize(BinarySerializer serializer);

  static Formula deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return FormulaEpley.load(deserializer);
      case 1:
        return FormulaBrzycki.load(deserializer);
      case 2:
        return FormulaLanders.load(deserializer);
      case 3:
        return FormulaLombardi.load(deserializer);
      case 4:
        return FormulaMayhew.load(deserializer);
      case 5:
        return FormulaOconner.load(deserializer);
      case 6:
        return FormulaWathan.load(deserializer);
      default:
        throw Exception('Unknown variant index for Formula: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Formula bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Formula.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class FormulaEpley extends Formula {
  const FormulaEpley() : super();

  static FormulaEpley load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaEpley();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaEpley;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaEpley';
  }
}

@immutable
class FormulaBrzycki extends Formula {
  const FormulaBrzycki() : super();

  static FormulaBrzycki load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaBrzycki();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaBrzycki;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaBrzycki';
  }
}

@immutable
class FormulaLanders extends Formula {
  const FormulaLanders() : super();

  static FormulaLanders load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaLanders();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaLanders;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaLanders';
  }
}

@immutable
class FormulaLombardi extends Formula {
  const FormulaLombardi() : super();

  static FormulaLombardi load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaLombardi();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaLombardi;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaLombardi';
  }
}

@immutable
class FormulaMayhew extends Formula {
  const FormulaMayhew() : super();

  static FormulaMayhew load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaMayhew();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaMayhew;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaMayhew';
  }
}

@immutable
class FormulaOconner extends Formula {
  const FormulaOconner() : super();

  static FormulaOconner load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaOconner();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaOconner;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaOconner';
  }
}

@immutable
class FormulaWathan extends Formula {
  const FormulaWathan() : super();

  static FormulaWathan load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaWathan();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaWathan;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'FormulaWathan';
  }
}
