import 'dumbbell_weight_preview.dart';
import 'package:flutter/material.dart';
import 'gym_rack_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/application/ui_settings_provider.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:fittin_v2/src/presentation/localization/app_strings.dart';
import 'package:fittin_v2/src/presentation/theme/fittin_theme.dart'
    show FittinTheme;
import 'package:fittin_v2/src/presentation/widgets/dashboard_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/barbell_plate_preview.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';

const _kilogramUnitOption = LoadUnits.kg;
const _poundUnitOption = 'lb';

class WeightToolsSheet extends ConsumerStatefulWidget {
  const WeightToolsSheet({
    super.key,
    this.initialWeight = 0,
    this.initialUnit = LoadUnits.kg,
    this.showApplyButton = false,
    this.exerciseName,
    this.dumbbell = false,
    this.perHand = true,
    this.onApply,
  });

  final double initialWeight;
  final String initialUnit;
  final bool showApplyButton;
  final String? exerciseName;
  final bool dumbbell, perHand;
  final void Function(double value, String unit)? onApply;

  @override
  ConsumerState<WeightToolsSheet> createState() => _WeightToolsSheetState();
}

class _WeightToolsSheetState extends ConsumerState<WeightToolsSheet> {
  late final TextEditingController _controller;
  late String _unit;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit == LoadUnits.lbs ? LoadUnits.lbs : LoadUnits.kg;
    _controller = TextEditingController(
      text: _formatNumber(widget.initialWeight),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context, ref);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);
    final kgBarWeight = ref.watch(kgBarWeightProvider);
    final lbBarWeight = ref.watch(lbBarWeightProvider);
    final parsedInput = double.tryParse(_controller.text.trim());
    final isValidInput =
        parsedInput != null && parsedInput.isFinite && parsedInput > 0;
    final rawInput = isValidInput ? parsedInput : 0.0;
    final convertedValue = convertWeight(
      rawInput,
      _unit,
      _unit == LoadUnits.kg ? LoadUnits.lbs : LoadUnits.kg,
    );
    final rack = ref.watch(gymRacksProvider).valueOrNull?.firstOrNull;
    final collarKg = ref.watch(defaultCollarProvider).valueOrNull ?? 0;
    final available = widget.dumbbell ? null : rack?.load(rawInput, _unit);
    final breakdown =
        available?.layout ??
        computePlateBreakdown(
          totalWeight: rawInput,
          collarEach: convertWeight(collarKg, LoadUnits.kg, _unit),
          unit: _unit,
          barWeight: _unit == LoadUnits.lbs ? lbBarWeight : kgBarWeight,
        );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          fittinTheme.pad,
          fittinTheme.pad,
          fittinTheme.pad,
          fittinTheme.pad + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DashboardBackButton(
                theme: fittinTheme,
                label: strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 10),
              Text(
                strings.weightToolsTitle,
                style: fittinTheme
                    .uiStyle(22, fittinTheme.fg)
                    .copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                widget.exerciseName == null
                    ? strings.weightToolsDescription
                    : strings.weightToolsExerciseDescription,
                style: fittinTheme.uiStyle(14, fittinTheme.fgDim),
              ),
              if (widget.exerciseName != null) ...[
                const SizedBox(height: 8),
                Text(
                  widget.exerciseName!,
                  style: fittinTheme
                      .uiStyle(14, fittinTheme.fg)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 20),
              GymRackSettings(zh: strings.isChinese),
              if (!widget.dumbbell) GymCollarSelector(zh: strings.isChinese),
              FittinSegmented(
                theme: fittinTheme,
                options: const [_kilogramUnitOption, _poundUnitOption],
                value: _unit == LoadUnits.kg
                    ? _kilogramUnitOption
                    : _poundUnitOption,
                onChange: (value) {
                  setState(() {
                    _unit = value == _kilogramUnitOption
                        ? LoadUnits.kg
                        : LoadUnits.lbs;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: strings.weightToolsInputLabel,
                  errorText: _controller.text.trim().isNotEmpty && !isValidInput
                      ? strings.enterValidLoad
                      : null,
                  suffixText: _unit == LoadUnits.kg
                      ? strings.kilogramSymbol
                      : strings.poundSymbol,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              _ResultCard(
                theme: fittinTheme,
                label: strings.convertedValue,
                value:
                    '${_formatNumber(convertedValue)} ${_unit == LoadUnits.kg ? strings.poundSymbol : strings.kilogramSymbol}',
              ),
              const SizedBox(height: 12),
              if (widget.dumbbell)
                SizedBox(
                  height: 155,
                  child: DumbbellWeightPreview(
                    theme: fittinTheme,
                    weight: rawInput,
                    unit: _unit,
                    perHand: widget.perHand,
                    isChinese: strings.isChinese,
                  ),
                )
              else
                _ResultCard(
                  theme: fittinTheme,
                  label: available == null
                      ? strings.defaultBarWeight
                      : strings.isChinese
                      ? '可装重量'
                      : 'Loadable weight',
                  value:
                      '${_formatNumber(available?.actual ?? (_unit == LoadUnits.kg ? kgBarWeight : lbBarWeight))} ${_unit == LoadUnits.kg ? strings.kilogramSymbol : strings.poundSymbol}',
                ),
              const SizedBox(height: 12),
              if (!widget.dumbbell)
                _ResultCard(
                  theme: fittinTheme,
                  label: strings.plateLoading,
                  value: _plateBreakdownLabel(strings, breakdown),
                  dimmed: !breakdown.exact,
                  visual: BarbellPlatePreview(
                    isChinese: strings.isChinese,
                    breakdown: breakdown,
                    semanticLabel: strings.barbellPlateSemantics(
                      _plateBreakdownLabel(strings, breakdown),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  if (widget.showApplyButton) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: !isValidInput
                            ? null
                            : () {
                                widget.onApply?.call(
                                  available?.actual ?? rawInput,
                                  _unit,
                                );
                                Navigator.of(context).pop();
                              },
                        child: Text(strings.useForCurrentSet),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _plateBreakdownLabel(AppStrings strings, PlateBreakdownResult result) {
    if (result.platesPerSide.isEmpty) {
      return strings.plateLoadingEmpty;
    }
    final joined = result.platesPerSide
        .map((plate) => '${_formatNumber(plate.weight)} × ${plate.count}')
        .join(' + ');
    if (result.exact) {
      return strings.plateLoadingPerSide(joined);
    }
    return strings.plateLoadingRemaining(
      joined,
      _formatNumber(result.unresolvedWeight),
      result.unit == LoadUnits.kg ? strings.kilogramUnit : strings.poundUnit,
    );
  }
}

class WeightToolsSettingsCard extends ConsumerStatefulWidget {
  const WeightToolsSettingsCard({super.key});

  @override
  ConsumerState<WeightToolsSettingsCard> createState() =>
      _WeightToolsSettingsCardState();
}

class _WeightToolsSettingsCardState
    extends ConsumerState<WeightToolsSettingsCard> {
  late final TextEditingController _kgController;
  late final TextEditingController _lbController;

  @override
  void initState() {
    super.initState();
    _kgController = TextEditingController();
    _lbController = TextEditingController();
  }

  @override
  void dispose() {
    _kgController.dispose();
    _lbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context, ref);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);
    final kgBarWeight = ref.watch(kgBarWeightProvider);
    final lbBarWeight = ref.watch(lbBarWeightProvider);
    _kgController.value = TextEditingValue(text: _formatNumber(kgBarWeight));
    _lbController.value = TextEditingValue(text: _formatNumber(lbBarWeight));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.weightToolsTitle,
          style: fittinTheme
              .uiStyle(16, fittinTheme.fg)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          strings.weightToolsSettingsDescription,
          style: fittinTheme.uiStyle(14, fittinTheme.fgDim),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _kgController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: strings.kilogramBarWeight,
                  suffixText: strings.kilogramSymbol,
                ),
                onSubmitted: (value) {
                  final parsed = double.tryParse(value.trim());
                  if (parsed != null && parsed > 0) {
                    ref.read(kgBarWeightProvider.notifier).update(parsed);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _lbController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: strings.poundBarWeight,
                  suffixText: strings.poundSymbol,
                ),
                onSubmitted: (value) {
                  final parsed = double.tryParse(value.trim());
                  if (parsed != null && parsed > 0) {
                    ref.read(lbBarWeightProvider.notifier).update(parsed);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FittinBtn(
          fittinTheme,
          strings.openConverter,
          icon: Icons.calculate_rounded,
          onPressed: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: fittinTheme.bg,
              builder: (_) => const WeightToolsSheet(),
            );
          },
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.theme,
    required this.label,
    required this.value,
    this.dimmed = false,
    this.visual,
  });

  final FittinTheme theme;
  final String label;
  final String value;
  final bool dimmed;
  final Widget? visual;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: theme.surface,
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme
                .uiStyle(12, theme.fgMuted)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          if (visual != null) ...[const SizedBox(height: 8), visual!],
          const SizedBox(height: 8),
          Text(
            value,
            style: theme
                .uiStyle(16, theme.fg)
                .copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.fg.withValues(alpha: dimmed ? 0.72 : 0.94),
                ),
          ),
        ],
      ),
    );
  }
}

String _formatNumber(double value) {
  if (value.truncateToDouble() == value) {
    return value.toStringAsFixed(0);
  }
  if ((value * 10).roundToDouble() / 10 == value) {
    return value.toStringAsFixed(1);
  }
  return value.toStringAsFixed(2);
}
