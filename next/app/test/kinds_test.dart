// Every word the app shows exists in both languages, and every kind the core can send has
// words of its own. The generated classes are not sealed, so a new kind from the core
// would otherwise be shown with a general word without anyone noticing.
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin/app/format.dart';
import 'package:fittin/app/strings.dart';
import 'package:fittin/app/version.dart';
import 'package:fittin/bridge/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every variant of an enum of the core, read from its index as the core would send it.
List<T> variants<T>(T Function(Uint8List bytes) read) {
  final found = <T>[];
  for (var index = 0; index < 100; index++) {
    final bytes = Uint8List(4)..buffer.asByteData().setUint32(0, index, Endian.little);
    try {
      found.add(read(bytes));
    } on Object {
      break;
    }
  }
  return found;
}

void main() {
  test('both languages have every string', () {
    expect(enStrings.keys.toSet().difference(zhStrings.keys.toSet()), isEmpty);
    expect(zhStrings.keys.toSet().difference(enStrings.keys.toSet()), isEmpty);
  });

  test('every kind of max has a name and a help of its own, in both languages', () {
    final kinds = variants(MaxKind.bincodeDeserialize);
    expect(kinds, hasLength(greaterThanOrEqualTo(3)));
    for (final kind in kinds) {
      final key = kindKey(kind);
      expect(key, isNot('maxOther'), reason: '${kind.runtimeType} needs words of its own');
      for (final strings in [enStrings, zhStrings]) {
        expect(strings[key], isNotNull, reason: key);
        expect(strings['${key}Help'], isNotNull, reason: '${key}Help');
      }
    }
    expect(kindText(Strings('en'), const MaxKindFiveRepMax()), '5-rep max');
    expect(kindText(Strings('zh'), const MaxKindFiveRepMax()), '五次最大重量');
  });

  test('the version the app shows is that of pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: $appVersion+'));
  });

  test('every reason for a backup has words', () {
    final whys = variants(BackupWhy.bincodeDeserialize);
    expect(whys, hasLength(4));
    expect({for (final why in whys) backupWhyKey(why)}, hasLength(4));
  });
}
