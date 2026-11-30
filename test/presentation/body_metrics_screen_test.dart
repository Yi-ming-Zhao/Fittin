import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/data/progress_repository.dart';
import 'package:fittin_v2/src/domain/models/body_metric.dart';
import 'package:fittin_v2/src/domain/models/progress_photo.dart';
import 'package:fittin_v2/src/presentation/screens/body_metrics_screen.dart';
import 'package:fittin_v2/src/presentation/widgets/charts/interactive_line_chart.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';

import '../support/in_memory_database_repository.dart';

void main() {
  testWidgets('empty body page uses a compact hero without duplicate CTA', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final hero = find.byKey(const ValueKey('body-empty-hero'));
    expect(hero, findsOneWidget);
    expect(tester.getSize(hero).height, lessThan(190));
    expect(find.text('Add first measurement'), findsOneWidget);
    expect(find.text('Add measurement'), findsNothing);
    expect(find.text('Measurement log'), findsNothing);
    expect(find.text('No photos yet'), findsOneWidget);
    expect(find.textContaining('Start with weight'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one photo is counted accurately on a narrow body page', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 568));
    final repository = InMemoryProgressRepository();
    await repository.saveProgressPhoto(
      ProgressPhoto(photoId: 'one', timestamp: DateTime(2026), filePath: ''),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 photo'), findsOneWidget);
    expect(find.text('No photos yet'), findsNothing);
    expect(find.textContaining('Add your first photo'), findsNothing);
    final trash = find.byIcon(Icons.delete_outline_rounded);
    await tester.ensureVisible(trash);
    await tester.tap(trash);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await repository.fetchProgressPhotos(), hasLength(1));
    await tester.tap(trash);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-progress-removal')));
    await tester.pumpAndSettle();
    expect(await repository.fetchProgressPhotos(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'invalid measurement is not silently dropped and an open form cannot save to a new account',
    (tester) async {
      final owner = StateProvider<String?>((ref) => 'first');
      final repo = InMemoryProgressRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWith((ref) => ref.watch(owner)),
            databaseRepositoryProvider.overrideWithValue(
              InMemoryDatabaseRepository(),
            ),
            progressRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: BodyMetricsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(BodyMetricsScreen)),
      );
      await tester.tap(find.text('Add first measurement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'typo');
      await tester.enterText(find.byType(TextField).last, 'QA');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Check the numeric values.'), findsOneWidget);
      expect(await repo.fetchBodyMetrics(ownerUserId: 'first'), isEmpty);
      await tester.enterText(find.byType(TextField).first, '72');
      container.read(owner.notifier).state = 'second';
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await repo.fetchBodyMetrics(ownerUserId: 'second'), isEmpty);
      expect(await repo.fetchBodyMetrics(ownerUserId: 'first'), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('body loading and error states stay top anchored', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 926));
    final pendingRepository = _PendingProgressRepository();

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('body-loading-scope'),
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(pendingRepository),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pump();

    final loading = find.byKey(const ValueKey('body-metrics-loading'));
    expect(loading, findsOneWidget);
    expect(tester.getCenter(loading).dy, lessThan(926 / 2));

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('body-error-scope'),
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(
            _ThrowingProgressRepository(),
          ),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final error = find.byKey(const ValueKey('body-metrics-error'));
    expect(error, findsOneWidget);
    expect(tester.getCenter(error).dy, lessThan(926 / 2));
  });

  testWidgets(
    'weight history uses dated axes, point details, and unit toggle',
    (tester) async {
      tester.view.physicalSize = const Size(390, 926);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final progressRepository = InMemoryProgressRepository();
      await progressRepository.saveBodyMetric(
        BodyMetric(
          metricId: 'weight-1',
          timestamp: DateTime(2026, 1, 2),
          weightKg: 80,
        ),
      );
      await progressRepository.saveBodyMetric(
        BodyMetric(
          metricId: 'weight-2',
          timestamp: DateTime(2026, 3, 18),
          weightKg: 78.5,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(
              InMemoryDatabaseRepository(),
            ),
            progressRepositoryProvider.overrideWithValue(progressRepository),
          ],
          child: const MaterialApp(home: BodyMetricsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final chartFinder = find.byKey(const ValueKey('body-weight-chart'));
      var chart = tester.widget<InteractiveLineChart>(chartFinder);
      expect(chart.xAxisLabel, 'Date');
      expect(chart.yAxisLabel, 'Weight');
      expect(chart.unit, 'kg');
      expect(chart.series.single.points.map((point) => point.date), [
        DateTime(2026, 1, 2),
        DateTime(2026, 3, 18),
      ]);

      await tester.tap(find.text('lb'));
      await tester.pump();
      chart = tester.widget<InteractiveLineChart>(chartFinder);
      expect(chart.unit, 'lb');
      expect(chart.series.single.points.last.value, closeTo(173.06, 0.01));
      expect(chart.series.single.points.last.detail, contains('-3.3 lb'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('body metrics localizes units, chart semantics, and history', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 926));
    final databaseRepository = InMemoryDatabaseRepository();
    await databaseRepository.saveAppLocale(AppLocale.zh);
    final progressRepository = InMemoryProgressRepository();
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'zh-body-1',
        timestamp: DateTime(2026, 3, 1),
        weightKg: 80,
        bodyFatPercent: 20,
        waistCm: 90,
      ),
    );
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'zh-body-2',
        timestamp: DateTime(2026, 3, 18),
        weightKg: 79.2,
        bodyFatPercent: 19.5,
        waistCm: 88,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(databaseRepository),
          progressRepositoryProvider.overrideWithValue(progressRepository),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('身体指标'), findsOneWidget);
    expect(find.text('体重（公斤）'), findsOneWidget);
    expect(find.text('CHECK-INS'), findsNothing);
    final chart = tester.widget<InteractiveLineChart>(
      find.byKey(const ValueKey('body-weight-chart')),
    );
    expect(chart.unit, '公斤');
    final semantics = tester.widget<Semantics>(
      find.byKey(const ValueKey('interactive-line-chart-semantics')),
    );
    expect(semantics.properties.label, contains('体重趋势。日期：'));
    expect(semantics.properties.label, contains('体重 · 公斤'));

    final verticalScroll = _verticalScrollable();
    final latestWaist = find.text('腰围 88.0 厘米');
    await _scrollUntilBuiltAndVisible(
      tester,
      target: latestWaist,
      scrollable: verticalScroll,
    );
    expect(find.text('79.2 公斤'), findsWidgets);
    expect(find.text('19.5%'), findsOneWidget);
    expect(latestWaist, findsOneWidget);
    expect(find.text('79.2 kg'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('body metrics reloads when the signed-in owner changes', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 926));
    final ownerProvider = StateProvider<String?>((ref) => 'owner-a');
    final progressRepository = InMemoryProgressRepository();
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'owner-a-weight',
        timestamp: DateTime(2026, 3, 18),
        weightKg: 71,
      ),
      ownerUserId: 'owner-a',
    );
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'owner-b-weight',
        timestamp: DateTime(2026, 3, 19),
        weightKg: 83,
      ),
      ownerUserId: 'owner-b',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWith((ref) => ref.watch(ownerProvider)),
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(progressRepository),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    InteractiveLineChart chart() => tester.widget<InteractiveLineChart>(
      find.byKey(const ValueKey('body-weight-chart')),
    );
    expect(chart().series.single.points.single.value, 71);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(BodyMetricsScreen)),
    );
    container.read(ownerProvider.notifier).state = 'owner-b';
    await tester.pumpAndSettle();

    expect(chart().series.single.points.single.value, 83);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'snapshot cards use each metric latest two values and measurement date',
    (tester) async {
      _setViewport(tester, const Size(390, 926));
      final progressRepository = InMemoryProgressRepository();
      for (final metric in [
        BodyMetric(
          metricId: 'waist-previous',
          timestamp: DateTime(2026, 1, 5),
          waistCm: 90,
        ),
        BodyMetric(
          metricId: 'body-fat-previous',
          timestamp: DateTime(2026, 2, 1),
          bodyFatPercent: 21,
        ),
        BodyMetric(
          metricId: 'waist-latest',
          timestamp: DateTime(2026, 3, 7),
          waistCm: 88,
        ),
        BodyMetric(
          metricId: 'body-fat-latest',
          timestamp: DateTime(2026, 3, 10),
          bodyFatPercent: 19,
        ),
        BodyMetric(
          metricId: 'newest-note-only',
          timestamp: DateTime(2026, 3, 18),
          note: 'Recovery felt good',
        ),
      ]) {
        await progressRepository.saveBodyMetric(metric);
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(
              InMemoryDatabaseRepository(),
            ),
            progressRepositoryProvider.overrideWithValue(progressRepository),
          ],
          child: const MaterialApp(home: BodyMetricsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final bodyFatCard = find.byKey(
        const ValueKey('body-metric-card-body-fat'),
      );
      final waistCard = find.byKey(const ValueKey('body-metric-card-waist'));
      await _scrollUntilBuiltAndVisible(
        tester,
        target: waistCard,
        scrollable: _verticalScrollable(),
      );

      final bodyFatValue = tester.widget<FittinBigNum>(
        find.descendant(of: bodyFatCard, matching: find.byType(FittinBigNum)),
      );
      final bodyFatDelta = tester.widget<FittinDelta>(
        find.descendant(of: bodyFatCard, matching: find.byType(FittinDelta)),
      );
      final waistValue = tester.widget<FittinBigNum>(
        find.descendant(of: waistCard, matching: find.byType(FittinBigNum)),
      );
      final waistDelta = tester.widget<FittinDelta>(
        find.descendant(of: waistCard, matching: find.byType(FittinDelta)),
      );

      expect(bodyFatValue.value, '19.0');
      expect(bodyFatDelta.value, -2);
      expect(
        find.descendant(of: bodyFatCard, matching: find.text('Mar 10')),
        findsOneWidget,
      );
      expect(waistValue.value, '88.0');
      expect(waistDelta.value, -2);
      expect(
        find.descendant(of: waistCard, matching: find.text('Mar 7')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final viewport in const [
    Size(390, 926),
    Size(390, 720),
    Size(390, 568),
    Size(320, 568),
  ]) {
    testWidgets(
      'body metrics keeps chart and history reachable at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        _setViewport(tester, viewport);
        final progressRepository = InMemoryProgressRepository();
        await progressRepository.saveBodyMetric(
          BodyMetric(
            metricId: 'mobile-body-1',
            timestamp: DateTime(2026, 3, 1),
            weightKg: 80,
            bodyFatPercent: 20,
            waistCm: 90,
          ),
        );
        await progressRepository.saveBodyMetric(
          BodyMetric(
            metricId: 'mobile-body-2',
            timestamp: DateTime(2026, 3, 18),
            weightKg: 79.2,
            bodyFatPercent: 19.5,
            waistCm: 88,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseRepositoryProvider.overrideWithValue(
                InMemoryDatabaseRepository(),
              ),
              progressRepositoryProvider.overrideWithValue(progressRepository),
            ],
            child: const MaterialApp(home: BodyMetricsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Body Metrics'), findsOneWidget);
        expect(find.byKey(const ValueKey('body-weight-chart')), findsOneWidget);
        final chart = tester.widget<InteractiveLineChart>(
          find.byKey(const ValueKey('body-weight-chart')),
        );
        final roominess = ((viewport.height - 568) / (926 - 568)).clamp(
          0.0,
          1.0,
        );
        expect(chart.height, closeTo(216 + (34 * roominess), 0.01));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Initial body layout must fit the viewport width.',
        );

        await _scrollUntilBuiltAndVisible(
          tester,
          target: find.byKey(const ValueKey('body-metric-card-check-ins')),
          scrollable: _verticalScrollable(),
        );
        final bodyFatRect = tester.getRect(
          find.byKey(const ValueKey('body-metric-card-body-fat')),
        );
        final waistRect = tester.getRect(
          find.byKey(const ValueKey('body-metric-card-waist')),
        );
        final checkInsRect = tester.getRect(
          find.byKey(const ValueKey('body-metric-card-check-ins')),
        );
        expect(bodyFatRect.top, closeTo(waistRect.top, 0.1));
        expect(checkInsRect.top, greaterThan(bodyFatRect.bottom));
        expect(checkInsRect.width, greaterThan(bodyFatRect.width * 1.9));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Snapshot cards must fit the viewport width.',
        );
        final verticalScroll = _verticalScrollable();
        final position = tester.state<ScrollableState>(verticalScroll).position;
        expect(position.maxScrollExtent, greaterThan(0));

        final historyHeading = find.text('MEASUREMENT LOG');
        await _scrollUntilBuiltAndVisible(
          tester,
          target: historyHeading,
          scrollable: verticalScroll,
        );
        expect(historyHeading, findsOneWidget);
        final historyRect = tester.getRect(historyHeading);
        expect(historyRect.top, lessThan(viewport.height));
        expect(historyRect.bottom, greaterThan(0));
        expect(position.pixels, greaterThan(0));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('body compact breakpoint uses safe content height', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 740));
    final progressRepository = InMemoryProgressRepository();
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'safe-height-body',
        timestamp: DateTime(2026, 3, 18),
        weightKg: 79.2,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(progressRepository),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(padding: EdgeInsets.only(top: 32)),
            child: BodyMetricsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chart = tester.widget<InteractiveLineChart>(
      find.byKey(const ValueKey('body-weight-chart')),
    );
    const safeContentHeight = 740.0 - 32.0;
    final roominess = ((safeContentHeight - 568) / (926 - 568)).clamp(0.0, 1.0);
    expect(chart.height, closeTo(216 + (34 * roominess), 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('body metrics uses three columns at the 520px breakpoint', (
    tester,
  ) async {
    _setViewport(tester, const Size(520, 926));
    final progressRepository = InMemoryProgressRepository();
    await progressRepository.saveBodyMetric(
      BodyMetric(
        metricId: 'wide-body-1',
        timestamp: DateTime(2026, 3, 18),
        weightKg: 79.2,
        bodyFatPercent: 19.5,
        waistCm: 88,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(
            InMemoryDatabaseRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(progressRepository),
        ],
        child: const MaterialApp(home: BodyMetricsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final bodyFatRect = tester.getRect(
      find.byKey(const ValueKey('body-metric-card-body-fat')),
    );
    final waistRect = tester.getRect(
      find.byKey(const ValueKey('body-metric-card-waist')),
    );
    final checkInsRect = tester.getRect(
      find.byKey(const ValueKey('body-metric-card-check-ins')),
    );
    expect(bodyFatRect.top, closeTo(waistRect.top, 0.1));
    expect(bodyFatRect.top, closeTo(checkInsRect.top, 0.1));
    expect(bodyFatRect.width, closeTo(waistRect.width, 0.1));
    expect(waistRect.width, closeTo(checkInsRect.width, 0.1));
    expect(tester.takeException(), isNull);
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _verticalScrollable() {
  return find
      .byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      )
      .first;
}

Future<void> _scrollUntilBuiltAndVisible(
  WidgetTester tester, {
  required Finder target,
  required Finder scrollable,
}) async {
  for (var attempt = 0; attempt < 12; attempt++) {
    if (target.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(target, 220, scrollable: scrollable);
      await tester.pump();
      return;
    }
    await tester.drag(scrollable, const Offset(0, -260));
    await tester.pump();
  }
}

class _PendingProgressRepository extends ProgressRepository {
  _PendingProgressRepository() : super();

  final Completer<List<BodyMetric>> _completer = Completer<List<BodyMetric>>();

  @override
  Future<List<BodyMetric>> fetchBodyMetrics({String? ownerUserId}) {
    return _completer.future;
  }
}

class _ThrowingProgressRepository extends ProgressRepository {
  _ThrowingProgressRepository() : super();

  @override
  Future<List<BodyMetric>> fetchBodyMetrics({String? ownerUserId}) {
    return Future<List<BodyMetric>>.error(StateError('body load failed'));
  }
}
