import 'package:flutter/material.dart';
import '../../domain/strength_review_period.dart';

class RelativeIntensityCard extends StatefulWidget {
  const RelativeIntensityCard({
    super.key,
    required this.rows,
    required this.zh,
    required this.details,
  });
  final List<ReviewSet> rows;
  final bool zh;
  final void Function(String, Iterable<ReviewSet>) details;
  @override
  State<RelativeIntensityCard> createState() => _IntensityState();
}

class _IntensityState extends State<RelativeIntensityCard> {
  ReviewCondition? selected;
  String kg = '';
  double threshold = 80;
  int revision = 0;
  @override
  Widget build(BuildContext context) {
    final zh = widget.zh;
    final choices = {
      for (final row in widget.rows)
        conditionOf(row): row.exercise.exerciseName,
    };
    if (choices.isEmpty) return const SizedBox.shrink();
    final key = choices.containsKey(selected) ? selected : null;
    final maximum = double.tryParse(kg.replaceAll(',', '.'));
    final result =
        key == null || maximum == null || !maximum.isFinite || maximum <= 0
        ? null
        : RelativeIntensityReview(widget.rows, key, maximum, threshold);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(zh ? '按动作查看相对强度' : 'Relative intensity by exercise'),
      children: [
        DropdownButtonFormField<ReviewCondition>(
          initialValue: key,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: zh ? '动作与器械条件' : 'Exercise and equipment',
          ),
          items: [
            for (final entry in choices.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  '${entry.value} · ${entry.key.equipment.isEmpty ? (zh ? "条件未记录" : "Conditions unknown") : entry.key.equipment}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() {
            selected = v;
            kg = '';
            revision++;
          }),
        ),
        if (key != null) ...[
          TextFormField(
            key: ValueKey(revision),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: zh
                  ? '这一时期同条件的实测单次上限（kg）'
                  : 'Measured maximum for this period and setup (kg)',
            ),
            onChanged: (v) => setState(() => kg = v),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final pct in [60, 70, 80, 85, 90, 95])
                ChoiceChip(
                  label: Text('≥ $pct%'),
                  selected: threshold == pct,
                  onSelected: (_) => setState(() => threshold = pct.toDouble()),
                ),
            ],
          ),
          Text(
            zh
                ? '仅用于本次查看，不改旧处方。条件缺失时请先核对原组。'
                : 'For this view only. Check the source sets if equipment conditions are unknown.',
          ),
        ],
        if (result != null) ...[
          ListTile(
            title: Text(zh ? '达到所选强度的实做次数' : 'Reps at or above threshold'),
            trailing: Text('${result.highReps}'),
            onTap: () =>
                widget.details(zh ? '达标原组' : 'Threshold sets', result.above),
          ),
          ListTile(
            title: const Text('INOL'),
            subtitle: Text(
              zh
                  ? '次数 ÷（100 − 相对重量百分数），逐组合计。'
                  : 'Sum of reps ÷ (100 − percent of measured maximum).',
            ),
            trailing: Text(
              result.included.isEmpty ? '—' : result.inol.toStringAsFixed(2),
            ),
            onTap: () => widget.details('INOL', result.included),
          ),
          if (result.excluded.isNotEmpty)
            ListTile(
              title: Text(zh ? '未计入 INOL 的组' : 'Sets excluded from INOL'),
              subtitle: Text(
                zh
                    ? '达到或超过上限、无可比负荷、递减段或非标准实做。'
                    : 'At/above maximum, non-comparable load, drop segments or non-standard execution.',
              ),
              trailing: Text('${result.excluded.length}'),
              onTap: () => widget.details(
                zh ? '排除的原组' : 'Excluded sets',
                result.excluded,
              ),
            ),
        ],
      ],
    );
  }
}
