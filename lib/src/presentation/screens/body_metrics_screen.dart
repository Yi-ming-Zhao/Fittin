import 'package:flutter/material.dart';
import 'personal_review_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/application/body_metrics_provider.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/domain/models/body_metric.dart';
import 'package:fittin_v2/src/domain/models/progress_photo.dart';
import 'package:fittin_v2/src/presentation/localization/app_strings.dart';
import 'package:fittin_v2/src/presentation/widgets/charts/interactive_line_chart.dart';
import 'package:fittin_v2/src/presentation/widgets/dashboard_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_card.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/local_photo_image.dart';
import 'package:fittin_v2/src/presentation/theme/fittin_theme.dart'
    show FittinTheme;

class BodyMetricsScreen extends ConsumerStatefulWidget {
  const BodyMetricsScreen({super.key});

  @override
  ConsumerState<BodyMetricsScreen> createState() =>
      _BodyMetricsScreenStateful();
}

enum _BodyWeightUnit { kg, lb }

class _BodyMetricsScreenStateful extends ConsumerState<BodyMetricsScreen> {
  _BodyWeightUnit _weightUnit = _BodyWeightUnit.kg;

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(bodyMetricsProvider);
    final photosAsync = ref.watch(progressPhotosProvider);
    final strings = AppStrings.of(context, ref);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);

    return Scaffold(
      backgroundColor: fittinTheme.bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final safeContentHeight =
              constraints.maxHeight - MediaQuery.paddingOf(context).top;
          final roominess = ((safeContentHeight - 568.0) / (926.0 - 568.0))
              .clamp(0.0, 1.0)
              .toDouble();
          const topPadding = 20.0;
          final majorGap = 18.0 + (10.0 * roominess);
          final sectionGap = 14.0 + (4.0 * roominess);
          final bottomPadding = 24.0 + (8.0 * roominess);
          final chartHeight = 216.0 + (34.0 * roominess);

          return metricsAsync.when(
            data: (metrics) {
              final screenState = _BodyMetricsScreenState.fromMetrics(metrics);

              return DashboardPageScaffold(
                maxContentWidth: 640,
                topPadding: topPadding,
                bottomPadding: bottomPadding,
                children: [
                  DashboardScreenHeader(title: strings.bodyMetrics),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrivateCheckIn(),
                        ),
                      ),
                      icon: const Icon(Icons.book_outlined),
                      label: Text(
                        strings.isChinese ? '个人身体日记' : 'Private check-in',
                      ),
                    ),
                  ),
                  SizedBox(height: majorGap),
                  _buildHeroCard(
                    context,
                    fittinTheme,
                    metrics,
                    screenState,
                    strings,
                    chartHeight: chartHeight,
                  ),
                  if (metrics.isNotEmpty) ...[
                    SizedBox(height: sectionGap),
                    DashboardSectionLabel(label: strings.currentSnapshot),
                    SizedBox(height: sectionGap),
                    _buildMetricGrid(context, fittinTheme, metrics, strings),
                  ],
                  SizedBox(height: majorGap),
                  DashboardSectionLabel(label: strings.progressPhotos),
                  SizedBox(height: sectionGap),
                  _buildProgressPhotos(
                    context,
                    fittinTheme,
                    strings,
                    photosAsync,
                  ),
                  if (screenState == _BodyMetricsScreenState.populated) ...[
                    SizedBox(height: sectionGap),
                    _buildCheckInCta(context, fittinTheme, strings),
                  ],
                  if (metrics.isNotEmpty) ...[
                    SizedBox(height: majorGap),
                    DashboardSectionLabel(label: strings.measurementLog),
                    SizedBox(height: sectionGap),
                    _buildHistoryList(context, fittinTheme, metrics, strings),
                  ],
                ],
              );
            },
            loading: () => _BodyMetricsLoadState(
              strings: strings,
              theme: fittinTheme,
              topPadding: topPadding,
            ),
            error: (error, _) => _BodyMetricsLoadState(
              strings: strings,
              theme: fittinTheme,
              topPadding: topPadding,
              message: strings.loadError(error),
              onRetry: () => ref.read(bodyMetricsProvider.notifier).reload(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressPhotos(
    BuildContext context,
    FittinTheme theme,
    AppStrings strings,
    AsyncValue<List<ProgressPhoto>> photosAsync,
  ) {
    return photosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => DashboardSurfaceCard(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: Text(strings.loadError(error))),
            TextButton(
              onPressed: () =>
                  ref.read(progressPhotosProvider.notifier).reload(),
              child: Text(strings.retry),
            ),
          ],
        ),
      ),
      data: (photos) => DashboardSurfaceCard(
        radius: 24,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    photos.length >= 2
                        ? strings.photoComparison
                        : photos.isEmpty
                        ? (strings.isChinese ? '暂无照片' : 'No photos yet')
                        : (strings.isChinese ? '1 张照片' : '1 photo'),
                    style: theme.uiStyle(12, theme.fgDim),
                  ),
                ),
                FittinBtn(
                  theme,
                  strings.addProgressPhoto,
                  size: 'sm',
                  icon: Icons.add_a_photo_rounded,
                  onPressed: () => _pickProgressPhoto(context, theme, strings),
                ),
              ],
            ),
            if (photos.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 180,
                child: Row(
                  children: [
                    for (final photo in photos.take(2)) ...[
                      if (photo != photos.first) const SizedBox(width: 10),
                      Expanded(
                        child: _ProgressPhotoTile(
                          photo: photo,
                          theme: theme,
                          onDelete: () async {
                            final notifier = ref.read(
                              progressPhotosProvider.notifier,
                            );
                            await _confirmProgressRemoval(
                              context,
                              strings,
                              title: strings.isChinese
                                  ? '删除这张进度照片？'
                                  : 'Delete this progress photo?',
                              date: photo.timestamp,
                              remove: () async {
                                if (identical(
                                  ref.read(progressPhotosProvider.notifier),
                                  notifier,
                                )) {
                                  await notifier.deletePhoto(photo.photoId);
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickProgressPhoto(
    BuildContext context,
    FittinTheme theme,
    AppStrings strings,
  ) async {
    final photos = ref.read(progressPhotosProvider.notifier);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: theme.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: Text(strings.chooseFromGallery),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded),
                title: Text(strings.takePhoto),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null ||
        !mounted ||
        !identical(photos, ref.read(progressPhotosProvider.notifier))) {
      return;
    }
    try {
      await photos.addPhoto(source: source);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _buildHeroCard(
    BuildContext context,
    FittinTheme theme,
    List<BodyMetric> metrics,
    _BodyMetricsScreenState screenState,
    AppStrings strings, {
    required double chartHeight,
  }) {
    final weightedMetrics = metrics
        .where((metric) => metric.weightKg != null)
        .toList();
    if (weightedMetrics.isNotEmpty) {
      return _buildWeightHero(
        context,
        theme,
        weightedMetrics,
        screenState,
        strings,
        chartHeight: chartHeight,
      );
    }

    return _BodyMetricsHeroEmptyState(
      theme: theme,
      title: screenState == _BodyMetricsScreenState.empty
          ? strings.recordFirstCheckIn
          : strings.noWeightTrendYet,
      actionLabel: screenState == _BodyMetricsScreenState.empty
          ? strings.addFirstMeasurement
          : strings.addCompleteMeasurement,
      onPressed: () => _showAddMetricDialog(context, theme),
    );
  }

  Widget _buildWeightHero(
    BuildContext context,
    FittinTheme theme,
    List<BodyMetric> weightedMetrics,
    _BodyMetricsScreenState screenState,
    AppStrings strings, {
    required double chartHeight,
  }) {
    final chronological = [...weightedMetrics]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final latestMetric = chronological.last;
    final latestWeightKg = latestMetric.weightKg!;
    final previousWeightKg = chronological.length > 1
        ? chronological[chronological.length - 2].weightKg
        : null;
    final scale = _weightUnit == _BodyWeightUnit.kg ? 1.0 : 2.2046226218;
    final unitSymbol = _weightUnit == _BodyWeightUnit.kg
        ? strings.kilogramSymbol
        : strings.poundSymbol;
    final unit = _weightUnit == _BodyWeightUnit.kg
        ? strings.kilogramUnit
        : strings.poundUnit;
    final latestWeight = latestWeightKg * scale;
    final previousWeight = previousWeightKg == null
        ? null
        : previousWeightKg * scale;
    final delta = _calculateDelta(latestWeight, previousWeight);
    final chartPoints = <DatedChartPoint>[
      for (var index = 0; index < chronological.length; index++)
        DatedChartPoint(
          date: chronological[index].timestamp,
          value: chronological[index].weightKg! * scale,
          detail: index == 0
              ? strings.firstWeightEntry
              : strings.weightPointDelta(
                  (chronological[index].weightKg! -
                          chronological[index - 1].weightKg!) *
                      scale,
                  unit,
                ),
        ),
    ];

    return DashboardSurfaceCard(
      radius: 34,
      padding: EdgeInsets.all(theme.pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FittinEyebrow(theme, strings.weightWithUnitLabel(unit)),
              // Unit segmented control
              FittinSegmented(
                theme: theme,
                options: [strings.kilogramSymbol, strings.poundSymbol],
                value: unitSymbol,
                onChange: (value) {
                  setState(() {
                    _weightUnit = value == strings.poundSymbol
                        ? _BodyWeightUnit.lb
                        : _BodyWeightUnit.kg;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittinBigNum(
                  theme,
                  latestWeight.toStringAsFixed(1),
                  size: 52,
                  color: theme.fg,
                  unit: unit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InteractiveLineChart(
            key: const ValueKey('body-weight-chart'),
            theme: theme,
            series: [
              DatedChartSeries(
                id: 'body-weight',
                label: strings.weightSeries,
                points: chartPoints,
              ),
            ],
            chartLabel: strings.weightProgression,
            xAxisLabel: strings.dateAxis,
            yAxisLabel: strings.weightAxis,
            unit: unit,
            emptyLabel: strings.noWeightTrendYet,
            selectionHint: strings.tapChartPoint,
            axisDateFormatter: strings.shortMonthDay,
            detailDateFormatter: strings.longDate,
            axisValueFormatter: (value) => value.toStringAsFixed(0),
            detailValueFormatter: (value) => value.toStringAsFixed(1),
            emptySemanticsFormatter: strings.chartEmptySemantics,
            summarySemanticsFormatter: strings.chartSummarySemantics,
            pointLabelFormatter: strings.chartPointLabel,
            height: chartHeight,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (delta != null) FittinDelta(theme, delta, unit: ' $unit'),
              if (delta != null) const SizedBox(width: 8),
              Expanded(
                child: Text(
                  delta == null
                      ? strings.shortMonthDay(latestMetric.timestamp)
                      : strings.sinceLastCheckIn,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.uiStyle(11, theme.fgMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricGrid(
    BuildContext context,
    FittinTheme theme,
    List<BodyMetric> metrics,
    AppStrings strings,
  ) {
    final bodyFatSnapshot = _findMetricSnapshot(
      metrics,
      (metric) => metric.bodyFatPercent,
    );
    final waistSnapshot = _findMetricSnapshot(
      metrics,
      (metric) => metric.waistCm,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = MediaQuery.sizeOf(context).width >= 520;
        final bodyFatCard = _MetricCard(
          key: const ValueKey('body-metric-card-body-fat'),
          theme: theme,
          strings: strings,
          label: strings.bodyFat,
          latestValue: bodyFatSnapshot.latestValue,
          previousValue: bodyFatSnapshot.previousValue,
          latestTimestamp: bodyFatSnapshot.latestTimestamp,
          unit: strings.percentUnit,
        );
        final waistCard = _MetricCard(
          key: const ValueKey('body-metric-card-waist'),
          theme: theme,
          strings: strings,
          label: strings.waist,
          latestValue: waistSnapshot.latestValue,
          previousValue: waistSnapshot.previousValue,
          latestTimestamp: waistSnapshot.latestTimestamp,
          unit: strings.centimeterUnit,
        );
        final checkInsCard = _MetricCard(
          key: const ValueKey('body-metric-card-check-ins'),
          theme: theme,
          strings: strings,
          label: strings.checkIns,
          latestValue: metrics.isEmpty ? null : metrics.length.toDouble(),
          previousValue: null,
          latestTimestamp: null,
          unit: '',
        );

        if (isWide) {
          return SizedBox(
            height: 144,
            child: Row(
              children: [
                Expanded(child: bodyFatCard),
                const SizedBox(width: 10),
                Expanded(child: waistCard),
                const SizedBox(width: 10),
                Expanded(child: checkInsCard),
              ],
            ),
          );
        }

        return Column(
          children: [
            SizedBox(
              height: 148,
              child: Row(
                children: [
                  Expanded(child: bodyFatCard),
                  const SizedBox(width: 10),
                  Expanded(child: waistCard),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, height: 120, child: checkInsCard),
          ],
        );
      },
    );
  }

  Widget _buildCheckInCta(
    BuildContext context,
    FittinTheme theme,
    AppStrings strings,
  ) {
    return DashboardSurfaceCard(
      radius: theme.radius,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.recordFirstCheckIn,
                  style: theme.displayStyle(17, theme.fg),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.bodyMetricsHeroEmptyBody,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.uiStyle(12, theme.fgDim).copyWith(height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FittinBtn(
            theme,
            strings.addMeasurement,
            icon: Icons.add_rounded,
            size: 'sm',
            onPressed: () => _showAddMetricDialog(context, theme),
          ),
        ],
      ),
    );
  }

  _MetricSnapshot _findMetricSnapshot(
    List<BodyMetric> metrics,
    double? Function(BodyMetric metric) selector,
  ) {
    final sorted = [...metrics]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    BodyMetric? latestMetric;
    double? latestValue;
    for (final metric in sorted) {
      final value = selector(metric);
      if (value == null) continue;
      if (latestMetric == null) {
        latestMetric = metric;
        latestValue = value;
        continue;
      }
      return _MetricSnapshot(
        latestValue: latestValue,
        previousValue: value,
        latestTimestamp: latestMetric.timestamp,
      );
    }
    return _MetricSnapshot(
      latestValue: latestValue,
      latestTimestamp: latestMetric?.timestamp,
    );
  }

  double? _calculateDelta(double? current, double? previous) {
    if (current == null || previous == null) {
      return null;
    }
    return current - previous;
  }

  Widget _buildHistoryList(
    BuildContext context,
    FittinTheme theme,
    List<BodyMetric> metrics,
    AppStrings strings,
  ) {
    if (metrics.isEmpty) {
      return DashboardSurfaceCard(
        radius: 24,
        padding: const EdgeInsets.all(18),
        child: Text(
          strings.bodyMeasurementLogEmpty,
          style: theme.uiStyle(14, theme.fgDim),
        ),
      );
    }

    return FittinCard(
      theme: theme,
      noPad: true,
      child: Column(
        children: [
          for (var i = 0; i < metrics.length; i++)
            _HistoryEntry(
              theme: theme,
              metric: metrics[i],
              strings: strings,
              showDivider: i < metrics.length - 1,
            ),
        ],
      ),
    );
  }

  Future<void> _showAddMetricDialog(
    BuildContext context,
    FittinTheme theme,
  ) async {
    final container = ProviderScope.containerOf(context);
    final metrics = container.read(bodyMetricsProvider.notifier);
    final weightController = TextEditingController();
    final bodyFatController = TextEditingController();
    final waistController = TextEditingController();
    final noteController = TextEditingController();
    String? validationError;
    var isSaving = false;

    final route = DialogRoute<void>(
      context: context,
      builder: (dialogContext) {
        final strings = AppStrings.fromLocale(
          container.read(appLocaleProvider),
        );
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: theme.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(theme.radius),
              side: BorderSide(color: theme.border),
            ),
            title: Text(
              strings.addMeasurementTitle,
              style: theme.displayStyle(22, theme.fg),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MetricTextField(
                    theme: theme,
                    controller: weightController,
                    label: strings.weightKgLabel,
                  ),
                  const SizedBox(height: 10),
                  _MetricTextField(
                    theme: theme,
                    controller: bodyFatController,
                    label: strings.bodyFatLabel,
                  ),
                  const SizedBox(height: 12),
                  _MetricTextField(
                    theme: theme,
                    controller: waistController,
                    label: strings.waistCmLabel,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    minLines: 2,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: strings.noteOptional,
                    ),
                    style: theme.uiStyle(14, theme.fg),
                  ),
                  if (validationError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      validationError!,
                      style: theme.uiStyle(12, theme.danger),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              FittinBtn(
                theme,
                strings.cancel,
                size: 'sm',
                variant: 'secondary',
                onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              ),
              FittinBtn(
                theme,
                strings.save,
                size: 'sm',
                onPressed: isSaving
                    ? null
                    : () async {
                        if (!mounted ||
                            !identical(
                              metrics,
                              container.read(bodyMetricsProvider.notifier),
                            )) {
                          Navigator.pop(dialogContext);
                          return;
                        }
                        for (final field in [
                          weightController,
                          bodyFatController,
                          waistController,
                        ]) {
                          final input = field.text.trim();
                          if (input.isNotEmpty &&
                              double.tryParse(input)?.isFinite != true) {
                            setDialogState(
                              () => validationError = strings.isChinese
                                  ? '请检查输入的数字。'
                                  : 'Check the numeric values.',
                            );
                            return;
                          }
                        }
                        final weight = double.tryParse(weightController.text);
                        final bodyFat = double.tryParse(bodyFatController.text);
                        final waist = double.tryParse(waistController.text);
                        final note = noteController.text.trim();

                        setDialogState(() {
                          isSaving = true;
                          validationError = null;
                        });
                        try {
                          await metrics.addMetric(
                            weight: weight,
                            bodyFat: bodyFat,
                            waist: waist,
                            note: note.isEmpty ? null : note,
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        } catch (error) {
                          if (!dialogContext.mounted) return;
                          final message = error is ArgumentError
                              ? error.message.toString()
                              : (strings.isChinese
                                    ? '保存失败，请检查输入或稍后重试。'
                                    : 'Save failed. Check the values and try again.');
                          setDialogState(() {
                            isSaving = false;
                            validationError = message;
                          });
                        }
                      },
              ),
            ],
          ),
        );
      },
    );
    await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    weightController.dispose();
    bodyFatController.dispose();
    waistController.dispose();
    noteController.dispose();
  }
}

class _ProgressPhotoTile extends StatelessWidget {
  const _ProgressPhotoTile({
    required this.photo,
    required this.theme,
    required this.onDelete,
  });

  final ProgressPhoto photo;
  final FittinTheme theme;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: theme.surfaceHi,
            child: buildLocalPhotoImage(
              photo.filePath,
              errorWidget: Center(
                child: Icon(Icons.broken_image_outlined, color: theme.fgMuted),
              ),
            ),
          ),
          Positioned(
            left: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.bgDeep.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  '${photo.timestamp.month}/${photo.timestamp.day}',
                  style: theme.uiStyle(10, theme.fg, FontWeight.w700),
                ),
              ),
            ),
          ),
          Positioned(
            right: 6,
            top: 6,
            child: IconButton.filledTonal(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyMetricsLoadState extends StatelessWidget {
  const _BodyMetricsLoadState({
    required this.strings,
    required this.theme,
    required this.topPadding,
    this.message,
    this.onRetry,
  });

  final AppStrings strings;
  final FittinTheme theme;
  final double topPadding;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return DashboardPageScaffold(
      maxContentWidth: 640,
      topPadding: topPadding,
      children: [
        DashboardScreenHeader(title: strings.bodyMetrics),
        const SizedBox(height: 28),
        DashboardSurfaceCard(
          radius: 26,
          padding: const EdgeInsets.all(20),
          child: message == null
              ? Row(
                  key: const ValueKey('body-metrics-loading'),
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        strings.startupPreparing,
                        style: theme.uiStyle(14, theme.fgDim),
                      ),
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey('body-metrics-error'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message!, style: theme.uiStyle(14, theme.fgDim)),
                    if (onRetry != null) ...[
                      const SizedBox(height: 16),
                      FittinBtn(
                        theme,
                        strings.retry,
                        key: const ValueKey('retry-body-metrics'),
                        size: 'sm',
                        icon: Icons.refresh_rounded,
                        onPressed: onRetry,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

enum _BodyMetricsScreenState {
  empty,
  partial,
  populated;

  factory _BodyMetricsScreenState.fromMetrics(List<BodyMetric> metrics) {
    if (metrics.isEmpty) {
      return _BodyMetricsScreenState.empty;
    }

    final latest = metrics.first;
    final hasWeight = latest.weightKg != null;
    final hasBodyFat = latest.bodyFatPercent != null;
    final hasWaist = latest.waistCm != null;
    final hasTrendContext = metrics
        .skip(1)
        .any(
          (metric) =>
              metric.weightKg != null ||
              metric.bodyFatPercent != null ||
              metric.waistCm != null,
        );

    if (hasWeight && hasBodyFat && hasWaist && hasTrendContext) {
      return _BodyMetricsScreenState.populated;
    }

    return _BodyMetricsScreenState.partial;
  }
}

class _BodyMetricsHeroEmptyState extends StatelessWidget {
  const _BodyMetricsHeroEmptyState({
    required this.theme,
    required this.title,
    required this.actionLabel,
    required this.onPressed,
  });

  final FittinTheme theme;
  final String title;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DashboardSurfaceCard(
      key: const ValueKey('body-empty-hero'),
      radius: 24,
      padding: const EdgeInsets.all(14),
      highlight: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.accentDim,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.timeline_rounded, color: theme.accent, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme
                      .uiStyle(16, theme.fg)
                      .copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                FittinBtn(
                  theme,
                  actionLabel,
                  icon: Icons.add_rounded,
                  size: 'sm',
                  variant: 'secondary',
                  onPressed: onPressed,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    super.key,
    required this.theme,
    required this.strings,
    required this.label,
    required this.latestValue,
    required this.previousValue,
    required this.latestTimestamp,
    required this.unit,
  });

  final FittinTheme theme;
  final AppStrings strings;
  final String label;
  final double? latestValue;
  final double? previousValue;
  final DateTime? latestTimestamp;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final delta = latestValue == null || previousValue == null
        ? null
        : latestValue! - previousValue!;
    final caption = latestValue == null
        ? strings.addThisMetricNextCheckIn
        : delta == null
        ? strings.comparisonNotAvailableYet
        : strings.bodyMetricChangeVsPrevious(delta, unit);

    return DashboardSurfaceCard(
      radius: theme.radiusSm,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme
                .uiStyle(9, theme.fgMuted)
                .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          const Spacer(),
          FittinBigNum(
            theme,
            latestValue == null
                ? '--'
                : latestValue!.toStringAsFixed(unit.isEmpty ? 0 : 1),
            unit: unit.isEmpty ? null : unit,
            size: 22,
          ),
          const SizedBox(height: 6),
          if (delta != null)
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: FittinDelta(
                  theme,
                  delta,
                  unit: unit.isEmpty ? '' : ' $unit',
                ),
              ),
            )
          else
            Text(
              caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.uiStyle(11, theme.fgDim),
            ),
          if (latestTimestamp != null) ...[
            const SizedBox(height: 3),
            Text(
              strings.shortMonthDay(latestTimestamp!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.uiStyle(10, theme.fgMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricSnapshot {
  const _MetricSnapshot({
    this.latestValue,
    this.previousValue,
    this.latestTimestamp,
  });

  final double? latestValue;
  final double? previousValue;
  final DateTime? latestTimestamp;
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({
    required this.theme,
    required this.metric,
    required this.strings,
    required this.showDivider,
  });

  final FittinTheme theme;
  final BodyMetric metric;
  final AppStrings strings;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final recordedItems = <String>[
      if (metric.weightKg != null) strings.kilograms(metric.weightKg!),
      if (metric.bodyFatPercent != null)
        strings.bodyFatHistoryValue(metric.bodyFatPercent!),
      if (metric.waistCm != null) strings.waistHistoryValue(metric.waistCm!),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: theme.border, width: 0.5))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              strings.shortMonthDay(metric.timestamp),
              style: theme.numStyle(12, theme.fgMuted),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (recordedItems.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: recordedItems
                        .map((item) => _HistoryPill(theme: theme, label: item))
                        .toList(),
                  ),
                ],
                if (metric.note != null && metric.note!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    metric.note!,
                    style: theme.uiStyle(12, theme.fgDim).copyWith(height: 1.4),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: strings.deleteMeasurement,
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () async {
              final container = ProviderScope.containerOf(
                context,
                listen: false,
              );
              final notifier = container.read(bodyMetricsProvider.notifier);
              await _confirmProgressRemoval(
                context,
                strings,
                title: strings.deleteMeasurement,
                date: metric.timestamp,
                remove: () async {
                  if (identical(
                    container.read(bodyMetricsProvider.notifier),
                    notifier,
                  )) {
                    await notifier.deleteMetric(metric.metricId);
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmProgressRemoval(
  BuildContext context,
  AppStrings strings, {
  required String title,
  required DateTime date,
  required Future<void> Function() remove,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(
        '${strings.shortMonthDay(date)} · ${strings.isChinese ? '删除也会同步到此账号的其他设备。' : 'Deletion also syncs to your other devices on this account.'}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(strings.cancel),
        ),
        TextButton(
          key: const ValueKey('confirm-progress-removal'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(strings.delete),
        ),
      ],
    ),
  );
  if (!context.mounted || confirmed != true) return;
  try {
    await remove();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.isChinese ? '未能删除，请重试。' : 'Could not delete. Try again.',
          ),
        ),
      );
    }
  }
}

class _HistoryPill extends StatelessWidget {
  const _HistoryPill({required this.theme, required this.label});

  final FittinTheme theme;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: theme.surfaceHi,
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: theme.fgDim,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricTextField extends StatelessWidget {
  const _MetricTextField({
    required this.theme,
    required this.controller,
    required this.label,
  });

  final FittinTheme theme;
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      style: TextStyle(color: theme.fg),
    );
  }
}
