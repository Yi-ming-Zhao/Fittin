@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/data/web_database_repository.dart';
import 'package:fittin_v2/src/data/web_local_store.dart';
import '../support/plan_edit_race_contract.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'two independent IndexedDB connections cannot overwrite a stale plan',
    () async {
      final name = 'plan_race_${DateTime.now().microsecondsSinceEpoch}';
      final a = await WebLocalStore.open(databaseName: name),
          b = await WebLocalStore.open(databaseName: name);
      addTearDown(a.close);
      addTearDown(b.close);
      await verifyPlanEditRace(
        WebDatabaseRepository(a),
        WebDatabaseRepository(b),
      );
    },
  );
}
