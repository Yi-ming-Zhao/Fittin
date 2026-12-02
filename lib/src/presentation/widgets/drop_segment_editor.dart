import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/training_plan.dart';
import '../../domain/weight_tools.dart';

class _Entry {
  _Entry(this.id, this.load, this.reps);
  String id, load, reps;
}

Future<List<DropSegment>?> editDropSegments(
  BuildContext context, {
  required bool zh,
  required bool prescription,
  required List<DropSegment> segments,
  List<DropSegment> targets = const [],
  String unit = LoadUnits.kg,
}) {
  final u = unit == LoadUnits.lbs ? LoadUnits.lbs : LoadUnits.kg;
  String input(double kg) => convertWeight(
    kg,
    LoadUnits.kg,
    u,
  ).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  List<_Entry> rows(List<DropSegment> values) => [
    for (final v in values) _Entry(v.id, input(v.kg), '${v.reps}'),
  ];
  var items = rows(segments), revision = 0;
  final originals = {
    for (final s in [...targets, ...segments]) s.id: s,
  };
  List<DropSegment>? parse() {
    final out = <DropSegment>[];
    for (final row in items) {
      final val = double.tryParse(row.load.trim().replaceAll(',', '.')),
          reps = int.tryParse(row.reps.trim());
      if (val == null ||
          !val.isFinite ||
          val <= 0 ||
          reps == null ||
          reps < 1 ||
          reps > 999) {
        return null;
      }
      final old = originals[row.id];
      final kg = old != null && input(old.kg) == row.load
          ? old.kg
          : convertWeight(val, u, LoadUnits.kg);
      if (kg > 2000) return null;
      out.add(DropSegment(row.id, kg, reps));
    }
    return out;
  }

  return showModalBottomSheet<List<DropSegment>>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        final data = parse();
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              16 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  prescription
                      ? (zh ? '计划递减段' : 'Prescribed drop segments')
                      : (zh ? '实做递减段' : 'Performed drop segments'),
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                Text(
                  zh
                      ? '首段保留在本组主记录。只在这里追加后续段，整组仍算一个正式组。'
                      : 'The main set is the first segment. Add continuations here; they count as one work set together.',
                ),
                if (!prescription && targets.isNotEmpty && items.isEmpty)
                  TextButton(
                    onPressed: () => update(() {
                      items = rows(targets);
                      revision++;
                    }),
                    child: Text(
                      zh ? '按计划填入已做段' : 'Use prescribed continuations',
                    ),
                  ),
                for (final (i, r) in items.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      key: ValueKey('$revision:${r.id}'),
                      children: [
                        Text('#${i + 2}'),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            initialValue: r.load,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: u == LoadUnits.lbs ? 'lb' : 'kg',
                            ),
                            onChanged: (v) => update(() => r.load = v),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            initialValue: r.reps,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: zh ? '次数' : 'Reps',
                            ),
                            onChanged: (v) => update(() => r.reps = v),
                          ),
                        ),
                        IconButton(
                          tooltip: zh ? '移除这段' : 'Remove segment',
                          onPressed: () => update(() => items.removeAt(i)),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: items.length >= 20
                      ? null
                      : () => update(
                          () => items.add(_Entry(const Uuid().v4(), '', '')),
                        ),
                  icon: const Icon(Icons.add),
                  label: Text(zh ? '追加一段' : 'Add segment'),
                ),
                FilledButton(
                  onPressed: data == null
                      ? null
                      : () => Navigator.pop(ctx, data),
                  child: Text(zh ? '保存到本组' : 'Save to set'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
