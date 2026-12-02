import 'package:flutter/material.dart';
import '../../domain/models/training_state.dart';

typedef SetObservation = ({
  String? outcome,
  int? rir,
  String? note,
  String? standard,
  String equipment,
});
Future<SetObservation?> editSetObservation(
  BuildContext context,
  bool zh,
  SessionSetState s,
) {
  String? outcome = s.outcome, standard = s.technicalStandard;
  int? rir = s.repsInReserve;
  var note = s.note ?? '', equipment = s.equipmentContext;
  return showModalBottomSheet<SetObservation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              zh ? '本组实际情况' : 'Set observations',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final v in [
                  ('missed', zh ? '未达次数' : 'Missed reps'),
                  ('failed', zh ? '失败' : 'Failed'),
                  ('assisted', zh ? '有辅助' : 'Assisted'),
                  ('partial', zh ? '部分幅度' : 'Partial ROM'),
                ])
                  FilterChip(
                    label: Text(v.$2),
                    selected: outcome == v.$1,
                    onSelected: (on) =>
                        update(() => outcome = on ? v.$1 : null),
                  ),
              ],
            ),
            Text(zh ? '还能做几次？' : 'Reps in reserve'),
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i <= 5; i++)
                  ChoiceChip(
                    label: Text('$i'),
                    selected: rir == i,
                    onSelected: (on) => update(() => rir = on ? i : null),
                  ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final v in [
                  ('met', zh ? '符合个人标准' : 'Standard met'),
                  ('not-met', zh ? '不符合个人标准' : 'Standard not met'),
                ])
                  ChoiceChip(
                    label: Text(v.$2),
                    selected: standard == v.$1,
                    onSelected: (on) =>
                        update(() => standard = on ? v.$1 : null),
                  ),
              ],
            ),
            TextFormField(
              initialValue: equipment,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: zh ? '器械或设置' : 'Machine or setup',
              ),
              onChanged: (v) => equipment = v,
            ),
            TextFormField(
              initialValue: note,
              maxLength: 400,
              decoration: InputDecoration(
                labelText: zh ? '训练备注' : 'Training note',
              ),
              onChanged: (v) => note = v,
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, (
                outcome: outcome,
                rir: rir,
                note: note.trim().isEmpty ? null : note.trim(),
                standard: standard,
                equipment: equipment.trim(),
              )),
              child: Text(zh ? '应用到本组' : 'Apply to set'),
            ),
          ],
        ),
      ),
    ),
  );
}
