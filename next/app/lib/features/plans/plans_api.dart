/// What the Plans tab asks the core. Kept here while the shared bridge is worked on.
library;

import '../../bridge/core.dart';

extension PlansCore on Core {
  Future<ProgramView> program(String id) async {
    final response = await ask(RequestProgram(id: id));
    return (response as ResponseProgram).value;
  }
}
