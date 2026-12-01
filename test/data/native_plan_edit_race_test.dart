import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import '../support/isar_test_helper.dart';
import '../support/plan_edit_race_contract.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'native concurrent editors retain both drafts and cloud resolution is atomic',
    () async {
      final db = await openTestIsar('plan_edit_race');
      addTearDown(() async {
        await db.isar.close();
        await db.directory.delete(recursive: true);
      });
      await verifyPlanEditRace(
        DatabaseRepository(db.isar),
        DatabaseRepository(db.isar),
      );
    },
  );
}
