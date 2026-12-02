import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import '../support/in_memory_database_repository.dart';
import 'package:fittin_v2/src/presentation/screens/personal_review_screen.dart';

void main() {
  testWidgets(
    'private entries require separate opt-in, hide content and can be erased',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('test'),
            databaseRepositoryProvider.overrideWithValue(
              InMemoryDatabaseRepository(),
            ),
          ],
          child: const MaterialApp(home: PrivateCheckIn()),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        await tester.pump();
        final f = find.text(text);
        if (f.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            f,
            220,
            scrollable: find.byType(Scrollable).first,
            maxScrolls: 12,
          );
        }
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('Private entries');
      await tap('Medication notes');
      await tap('Not now');
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
      await tap('Medication notes');
      await tap('I am an adult and opt in');
      await tester.enterText(find.byType(TextFormField), 'synthetic only');
      await tap('Save');
      expect(find.text('synthetic only'), findsNothing);
      expect(
        (await const FlutterSecureStorage().readAll()).values.single,
        contains('synthetic only'),
      );
      await tap('Postpartum notes');
      expect(find.text('I am an adult and opt in'), findsOneWidget);
      await tap('Not now');
      await tap('Medication notes');
      await tester.enterText(find.byType(TextFormField), '');
      await tap('Delete entry');
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    },
  );
}
