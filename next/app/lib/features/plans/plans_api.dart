/// What only the Plans tab asks the core.
library;

import '../../bridge/core.dart';

extension PlansCore on Core {
  /// The days of week 1 as a run with these maxes would suggest them. Nothing is saved.
  Future<List<PlannedDay>> startPreview(String program, List<LiftMax> maxes) async {
    final response = await ask(RequestStartPreview(program: program, maxes: maxes));
    return (response as ResponseStartPreview).value;
  }
}
