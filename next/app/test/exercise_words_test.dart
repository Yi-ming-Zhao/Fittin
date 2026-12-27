// Every word the library knows about an exercise has a text of its own in both languages,
// and is in the lists the app lets the lifter choose from.
import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/me/gym_sheets.dart';
import 'package:fittin/features/me/me_strings.dart';
import 'package:fittin/widgets/exercise_words.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kinds_test.dart' show variants;

void main() {
  void check<T>(
    String what,
    T Function(Uint8List bytes) read,
    String Function(Strings s, T one) word, [
    List<T>? listed,
  ]) => test(what, () {
    final all = variants(read);
    expect(all, isNotEmpty);
    if (listed != null) expect(listed.toSet(), all.toSet());
    for (final language in ['en', 'zh']) {
      final words = [for (final one in all) word(Strings(language), one)];
      expect(words, everyElement(isNotEmpty), reason: language);
      expect(words.toSet(), hasLength(all.length), reason: '$language: $words');
    }
  });

  check(
    'equipment',
    EquipmentKind.bincodeDeserialize,
    (s, one) => s.equipment(one),
    equipmentKinds,
  );
  check('muscles', Muscle.bincodeDeserialize, (s, one) => s.muscle(one), muscles);
  check('movements', Movement.bincodeDeserialize, (s, one) => s.movement(one), movements);
  check('loads', LoadMeaning.bincodeDeserialize, (s, one) => s.loadMeaning(one), loadMeanings);
  check('variations', Variation.bincodeDeserialize, (s, one) => s.variation(one), variations);
  check('sides', Laterality.bincodeDeserialize, (s, one) => s.laterality(one), lateralities);
  check('grips', Grip.bincodeDeserialize, (s, one) => s.grip(one), grips);
  check('positions', Position.bincodeDeserialize, (s, one) => s.position(one), positions);
  check(
    'measurements',
    Measurement.bincodeDeserialize,
    (s, one) => s.measurement(one),
    measurements,
  );
  check('techniques', Technique.bincodeDeserialize, (s, one) => s.technique(one), techniques);
  check(
    'problems of an exercise',
    ExerciseProblem.bincodeDeserialize,
    (s, one) => s.exerciseProblem(one),
  );

  test('problems of a gym', () {
    for (final problem in variants(GymProblem.bincodeDeserialize)) {
      expect(gymProblemText(const Strings('en'), problem), isNot(meEn['gpOther']));
    }
  });

  test('a list of words reads as a sentence', () {
    const both = [MuscleChest(), MuscleAnteriorDeltoids()];
    expect(const Strings('en').musclesOf(both), 'Chest, front delts');
    expect(const Strings('zh').musclesOf(both), '胸部、三角肌前束');
  });
}
