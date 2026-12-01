import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/presentation/widgets/set_camera_capture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'missing camera on narrow phone is recoverable and never claims to record',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [currentUserIdProvider.overrideWithValue('local-owner')],
          child: MaterialApp(
            home: SetCameraCapture(
              owner: 'local-owner',
              zh: true,
              discover: () async => [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('重试'), findsOneWidget);
      expect(find.text('结束录像'), findsNothing);
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('将此片段保存到本组'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
