import 'dart:convert' show utf8;
import '../../data/private_file_export.dart';
import '../../domain/plan_documents.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/application/services/export_service.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/presentation/localization/app_strings.dart';
import 'package:fittin_v2/src/presentation/localization/plan_text.dart';
import 'package:fittin_v2/src/presentation/theme/domain_color_palettes.dart';
import 'package:fittin_v2/src/presentation/widgets/dashboard_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';

final _sharePayloadProvider = FutureProvider.autoDispose
    .family<String, PlanTemplate>(
      (ref, template) => ExportService.exportTemplateToSharePayload(template),
    );

class ShareScreen extends ConsumerWidget {
  const ShareScreen({super.key, required this.planTemplate});

  static const _maxQrBytePayload = 2953;

  final PlanTemplate planTemplate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _sharePayloadProvider(planTemplate);
    final payload = ref.watch(provider);
    final strings = AppStrings.of(context, ref);
    return payload.when(
      data: (value) => _content(context, ref, value),
      loading: () => DashboardPageScaffold(
        children: [
          DashboardScreenHeader(
            title: strings.shareTrainingPlan,
            showBackButton: Navigator.canPop(context),
          ),
          const Center(child: CircularProgressIndicator()),
        ],
      ),
      error: (_, _) => DashboardPageScaffold(
        children: [
          DashboardScreenHeader(
            title: strings.shareTrainingPlan,
            showBackButton: Navigator.canPop(context),
          ),
          Text(strings.shareUnavailable),
          TextButton(
            onPressed: () => ref.invalidate(provider),
            child: Text(strings.retry),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, String sharePayload) {
    final locale = ref.watch(appLocaleProvider);
    final strings = AppStrings.of(context, ref);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);
    final qrValidation = sharePayload.length <= _maxQrBytePayload
        ? QrValidator.validate(
            data: sharePayload,
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.L,
          )
        : null;
    final canPop = Navigator.of(context).canPop();
    Future<void> saveFile(bool calendar) async {
      final zh = strings.isChinese;
      try {
        String data;
        if (calendar) {
          final day = await showDialog<Workout>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: Text(zh ? '选择训练日' : 'Choose a workout'),
              children: [
                for (final d in planTemplate.workouts)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, d),
                    child: Text('${d.dayLabel} · ${d.name}'),
                  ),
              ],
            ),
          );
          if (day == null || !context.mounted) return;
          final date = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(1970),
            lastDate: DateTime(2100),
          );
          if (date == null || !context.mounted) return;
          data = PlanDocuments.calendarDay(
            planTemplate,
            day,
            date,
            DateTime.now(),
          );
        } else {
          data = PlanDocuments.printable(planTemplate, zh);
        }
        final box = context.findRenderObject() as RenderBox;
        final ext = calendar ? 'ics' : 'html';
        await exportPrivateFile(
          Uint8List.fromList(utf8.encode(data)),
          'fittin-plan.$ext',
          box.localToGlobal(Offset.zero) & box.size,
          mime: calendar ? 'text/calendar' : 'text/html',
          extension: ext,
        );
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(zh ? '文件未导出。' : 'File could not be exported.'),
            ),
          );
        }
      }
    }

    return DashboardPageScaffold(
      layout: DashboardPageLayout.detail,
      children: [
        DashboardScreenHeader(
          title: strings.shareTrainingPlan,
          subtitle: localizedTemplateName(planTemplate, locale),
          showBackButton: canPop,
        ),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => saveFile(false),
              icon: const Icon(Icons.print_outlined),
              label: Text(
                strings.isChinese ? '导出打印版' : 'Export printable plan',
              ),
            ),
            TextButton.icon(
              onPressed: () => saveFile(true),
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                strings.isChinese ? '训练日导出到日历' : 'Export a calendar day',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        DashboardSurfaceCard(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
          highlight: true,
          child: Column(
            children: [
              if (qrValidation?.isValid ?? false) ...[
                Text(
                  strings.qrContainsPlan,
                  textAlign: TextAlign.center,
                  style: fittinTheme
                      .uiStyle(14, fittinTheme.fgDim)
                      .copyWith(height: 1.45),
                ),
                const SizedBox(height: 20),
              ],
              if (qrValidation?.isValid ?? false)
                LayoutBuilder(
                  builder: (context, constraints) {
                    const qrPadding = 18.0;
                    final qrSize = math.min(
                      260.0,
                      math.max(0.0, constraints.maxWidth - (qrPadding * 2)),
                    );
                    return Container(
                      key: const ValueKey('plan-share-qr'),
                      padding: const EdgeInsets.all(qrPadding),
                      decoration: BoxDecoration(
                        color: ExportPalette.canvas,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: ExportPalette.ink.withValues(alpha: 0.26),
                            blurRadius: 30,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: QrImageView.withQr(
                        qr: qrValidation!.qrCode!,
                        size: qrSize,
                        backgroundColor: ExportPalette.qrBackground,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.circle,
                          color: ExportPalette.qrForeground,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.circle,
                          color: ExportPalette.qrForeground,
                        ),
                      ),
                    );
                  },
                )
              else
                Container(
                  key: const ValueKey('plan-share-too-large'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: fittinTheme.surfaceHi,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: fittinTheme.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.data_object_rounded,
                        color: fittinTheme.accent,
                        size: 30,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        strings.planTooLargeForQr,
                        textAlign: TextAlign.center,
                        style: fittinTheme.uiStyle(
                          16,
                          fittinTheme.fg,
                          FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.planTooLargeForQrDetail,
                        textAlign: TextAlign.center,
                        style: fittinTheme
                            .uiStyle(13, fittinTheme.fgDim)
                            .copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FittinBtn(
                fittinTheme,
                strings.copyPlanData,
                key: const ValueKey('copy-plan-share-payload'),
                icon: Icons.copy_rounded,
                onPressed: () async {
                  try {
                    await Clipboard.setData(ClipboardData(text: sharePayload));
                  } catch (_) {
                    if (!context.mounted) return;
                    await showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(strings.copyPlanData),
                        content: SingleChildScrollView(
                          child: SelectableText(sharePayload),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              MaterialLocalizations.of(
                                context,
                              ).closeButtonLabel,
                            ),
                          ),
                        ],
                      ),
                    );
                    return;
                  }
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(strings.planDataCopied),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PastePlanDialog extends ConsumerStatefulWidget {
  const PastePlanDialog({super.key});

  @override
  ConsumerState<PastePlanDialog> createState() => _PastePlanDialogState();
}

class _PastePlanDialogState extends ConsumerState<PastePlanDialog> {
  final _code = TextEditingController();
  PlanTemplate? _preview;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final owner = ref.read(currentUserIdProvider);
    final gateway = ref.read(todayWorkoutGatewayProvider);
    final preview = _preview;
    final strings = AppStrings.of(context, ref);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (preview == null) {
        final parsed = await ExportService.importTemplateFromSharePayload(
          _code.text,
        );
        if (!mounted || ref.read(currentUserIdProvider) != owner) return;
        setState(() => _preview = parsed);
      } else {
        final imported = await gateway.importSharedTemplate(preview);
        if (!mounted || ref.read(currentUserIdProvider) != owner) return;
        Navigator.pop(context, imported);
      }
    } catch (_) {
      if (mounted && ref.read(currentUserIdProvider) == owner) {
        setState(
          () => _error = preview == null
              ? strings.invalidPlanCode
              : strings.planImportFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentUserIdProvider, (old, next) {
      if (old != next && mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    });
    final strings = AppStrings.of(context, ref);
    final preview = _preview;
    return AlertDialog(
      title: Text(strings.pastePlan),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (preview == null)
            TextField(
              controller: _code,
              enabled: !_busy,
              maxLines: 3,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: strings.pastePlanHint),
            )
          else
            Text(localizedTemplateName(preview, ref.watch(appLocaleProvider))),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            preview == null ? strings.previewPlan : strings.importPlanCopy,
          ),
        ),
      ],
    );
  }
}

class QRScannerScreen extends ConsumerStatefulWidget {
  const QRScannerScreen({super.key});

  @override
  ConsumerState<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends ConsumerState<QRScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context, ref);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);

    return Scaffold(
      backgroundColor: fittinTheme.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: controller,
              onDetect: (capture) async {
                if (_isProcessing) {
                  return;
                }

                String? code;
                for (final barcode in capture.barcodes) {
                  final rawValue = barcode.rawValue;
                  if (rawValue != null && rawValue.isNotEmpty) {
                    code = rawValue;
                    break;
                  }
                }
                if (code == null) {
                  return;
                }

                setState(() => _isProcessing = true);

                try {
                  final gateway = ref.read(todayWorkoutGatewayProvider);
                  final owner = ref.read(currentUserIdProvider);
                  final parsed =
                      await ExportService.importTemplateFromSharePayload(code);
                  if (!context.mounted ||
                      owner != ref.read(currentUserIdProvider)) {
                    return;
                  }
                  final importedTemplate = await gateway.importSharedTemplate(
                    parsed,
                  );

                  if (!context.mounted ||
                      owner != ref.read(currentUserIdProvider)) {
                    return;
                  }

                  Navigator.of(context).pop(importedTemplate);
                } catch (_) {
                  if (!context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(strings.invalidPlanQr),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  Future<void>.delayed(const Duration(seconds: 2), () {
                    if (mounted) {
                      setState(() => _isProcessing = false);
                    }
                  });
                }
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(fittinTheme.pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashboardBackButton(
                    theme: fittinTheme,
                    label: strings.shareTrainingPlan,
                  ),
                  const Spacer(),
                  DashboardSurfaceCard(
                    radius: 26,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      strings.scanPlanQr,
                      style: fittinTheme
                          .uiStyle(15, fittinTheme.fg)
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
