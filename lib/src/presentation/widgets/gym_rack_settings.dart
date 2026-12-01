import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../application/auth_provider.dart';
import '../../domain/gym_rack.dart';
import '../../domain/models/training_plan.dart';

final defaultCollarProvider = FutureProvider<double>((ref) async {
  final key = 'fittin.collarKg:${jsonEncode(ref.watch(currentUserIdProvider))}';
  return (await SharedPreferences.getInstance()).getDouble(key) ?? 0;
});

class GymCollarSelector extends ConsumerWidget {
  const GymCollarSelector({super.key, required this.zh});
  final bool zh;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(currentUserIdProvider),
        list = ref.watch(gymRacksProvider).valueOrNull ?? [],
        rack = list.firstOrNull;
    final current =
        rack?.collarEach ?? ref.watch(defaultCollarProvider).valueOrNull ?? 0;
    final competition =
        (current - (rack?.unit == LoadUnits.lbs ? 2.5 / 0.45359237 : 2.5))
            .abs() <
        0.001;
    Future<void> choose(bool weighted) async {
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted || ref.read(currentUserIdProvider) != owner) return;
      if (rack == null) {
        await prefs.setDouble(
          'fittin.collarKg:${jsonEncode(owner)}',
          weighted ? 2.5 : 0,
        );
        if (context.mounted) ref.invalidate(defaultCollarProvider);
      } else {
        final updated = {
          ...rack.toJson(),
          'collarEach': weighted
              ? (rack.unit == LoadUnits.lbs ? 2.5 / 0.45359237 : 2.5)
              : 0,
        };
        await prefs.setString(
          _rackKey(owner),
          jsonEncode([updated, ...list.skip(1).map((r) => r.toJson())]),
        );
        if (context.mounted) ref.invalidate(gymRacksProvider);
      }
    }

    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: Text(zh ? '弹簧夹 · 不计重' : 'Spring clips · uncounted'),
          selected: current == 0,
          onSelected: (_) => choose(false),
        ),
        ChoiceChip(
          label: Text(zh ? '计重卡扣 · 2.5 kg/只' : 'Collars · 2.5 kg each'),
          selected: competition,
          onSelected: (_) => choose(true),
        ),
        if (current > 0 && !competition)
          Chip(
            label: Text(
              '${zh ? "自定每只" : "Custom each"} $current ${rack?.unit ?? "kg"}',
            ),
          ),
      ],
    );
  }
}

final gymRacksProvider = FutureProvider<List<GymRack>>((ref) async {
  final key = _rackKey(ref.watch(currentUserIdProvider));
  final raw = (await SharedPreferences.getInstance()).getString(key);
  if (raw == null) return [];
  return (jsonDecode(raw) as List)
      .map((e) => GymRack.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});
String _rackKey(String? owner) => 'fittin.gymRacks.${jsonEncode(owner)}';

class GymRackSettings extends ConsumerWidget {
  const GymRackSettings({super.key, required this.zh});
  final bool zh;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(currentUserIdProvider);
    final list = ref.watch(gymRacksProvider).valueOrNull ?? [];
    Future<void> save(List<GymRack> values) async {
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted || ref.read(currentUserIdProvider) != owner) return;
      await prefs.setString(
        _rackKey(owner),
        jsonEncode(values.map((e) => e.toJson()).toList()),
      );
      if (context.mounted) ref.invalidate(gymRacksProvider);
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.fitness_center),
      title: Text(zh ? '场馆与配片' : 'Gyms & plates'),
      subtitle: Text(
        list.firstOrNull?.name ?? (zh ? '使用标准杠铃片' : 'Standard plate set'),
      ),
      onTap: () async {
        final result = await showModalBottomSheet<Object>(
          context: context,
          isScrollControlled: true,
          builder: (ctx) => _RackForm(zh: zh, racks: list),
        );
        if (result is GymRack) {
          await save([result, ...list.where((e) => e.name != result.name)]);
        }
        if (result == 'standard' && context.mounted) {
          final clear = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(
                zh
                    ? '删除本机所有场馆器材配置？'
                    : 'Delete all gym profiles on this device?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(zh ? '保留' : 'Keep'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(zh ? '删除' : 'Delete'),
                ),
              ],
            ),
          );
          if (clear == true) await save([]);
        }
      },
    );
  }
}

class _RackForm extends StatefulWidget {
  const _RackForm({required this.zh, required this.racks});
  final bool zh;
  final List<GymRack> racks;
  @override
  State<_RackForm> createState() => _RackFormState();
}

class _RackFormState extends State<_RackForm> {
  String name = '',
      bar = '20',
      collar = '0',
      stock = '25:4,20:4,15:2,10:2,5:2,2.5:2,1.25:2',
      unit = LoadUnits.kg,
      barUnit = LoadUnits.kg;
  String? error;
  String step = '', bells = '', machines = '';
  int revision = 0;
  void editGym(GymRack g) {
    setState(() {
      revision++;
      name = g.name;
      bar = g.bar.toString();
      collar = g.collarEach.toString();
      barUnit = g.barUnit;
      unit = g.unit;
      stock = g.stock.entries.map((e) => '${e.key}:${e.value}').join(',');
      step = g.step?.toString() ?? '';
      bells = g.dumbbells.join(',');
      machines = g.machines.entries
          .map((e) => '${e.key}:${e.value}')
          .join('\n');
    });
  }

  @override
  Widget build(BuildContext context) {
    final zh = widget.zh;
    Widget field(String label, String initial, ValueChanged<String> onChange) =>
        TextFormField(
          key: ValueKey("$revision:$label"),
          initialValue: initial,
          decoration: InputDecoration(labelText: label),
          onChanged: onChange,
        );
    Widget units(String value, ValueChanged<String> update) =>
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: LoadUnits.kg, label: Text('kg')),
            ButtonSegment(value: LoadUnits.lbs, label: Text('lb')),
          ],
          selected: {value},
          onSelectionChanged: (v) => setState(() => update(v.single)),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              zh ? '场馆器材' : 'Gym equipment',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Wrap(
              children: [
                for (final g in widget.racks)
                  InputChip(
                    label: Text(g.name),
                    onPressed: () => Navigator.pop(context, g),
                    deleteIcon: const Icon(Icons.edit_outlined, size: 16),
                    deleteButtonTooltipMessage: zh ? '编辑器材' : 'Edit equipment',
                    onDeleted: () => editGym(g),
                  ),
              ],
            ),
            field(zh ? '场馆名称' : 'Gym name', name, (s) => name = s),
            field(zh ? '空杆重量' : 'Empty bar weight', bar, (s) => bar = s),
            units(barUnit, (s) => barUnit = s),
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: Text(zh ? '弹簧夹 · 不计重' : 'Spring · uncounted'),
                  selected: double.tryParse(collar) == 0,
                  onSelected: (_) => setState(() {
                    collar = '0';
                    revision++;
                  }),
                ),
                ChoiceChip(
                  label: Text(
                    zh ? '计重卡扣 · 每只 2.5 kg' : 'Competition · 2.5 kg each',
                  ),
                  selected: (double.tryParse(collar) ?? 0) > 0,
                  onSelected: (_) => setState(() {
                    collar = (unit == LoadUnits.lbs ? 2.5 / 0.45359237 : 2.5)
                        .toString();
                    revision++;
                  }),
                ),
              ],
            ),
            field(
              zh ? '每侧卡箍重量' : 'Collar weight per side',
              collar,
              (s) => collar = s,
            ),
            field(
              zh
                  ? '片重:总片数（用逗号分隔）'
                  : 'Plate weight:total quantity (comma separated)',
              stock,
              (s) => stock = s,
            ),
            units(unit, (s) => unit = s),
            ExpansionTile(
              title: Text(zh ? '器械与加重档位' : 'Machine setups and increments'),
              children: [
                field(
                  zh ? '按钮每次加重（场馆单位）' : 'Load increment (gym unit)',
                  step,
                  (s) => step = s,
                ),
                field(
                  zh ? '单只哑铃档位，如 5,7.5,10' : 'Single dumbbells, e.g. 5,7.5,10',
                  bells,
                  (s) => bells = s,
                ),
                TextFormField(
                  key: ValueKey('machines:$revision'),
                  initialValue: machines,
                  minLines: 2,
                  maxLines: 6,
                  onChanged: (s) => machines = s,
                  decoration: InputDecoration(
                    labelText: zh
                        ? '每行 型号:立柱/安全杠/垫脚/座椅设置'
                        : 'One per line: machine:uprights/safeties/footrest/seat',
                  ),
                ),
              ],
            ),
            if (error != null) Text(error!),
            Wrap(
              children: [
                FilledButton(
                  onPressed: () {
                    try {
                      final pairs = stock.replaceAll('，', ',').split(',');
                      final parsed = <double, int>{};
                      for (final p in pairs) {
                        final a = p.trim().split(':');
                        if (a.length != 2) throw const FormatException();
                        parsed[double.parse(a.first)] = int.parse(a.last);
                      }
                      Navigator.pop(
                        context,
                        GymRack(
                          name: name.trim(),
                          bar: double.parse(bar),
                          barUnit: barUnit,
                          collarEach: double.parse(collar),
                          unit: unit,
                          stock: parsed,
                          step: step.trim().isEmpty ? null : double.parse(step),
                          dumbbells: bells.trim().isEmpty
                              ? []
                              : bells
                                    .replaceAll('，', ',')
                                    .split(',')
                                    .map((s) => double.parse(s.trim()))
                                    .toList(),
                          machines: Map.fromEntries(
                            machines
                                .split('\n')
                                .where((s) => s.trim().isNotEmpty)
                                .map((s) {
                                  final at = s.indexOf(':');
                                  if (at <= 0) throw const FormatException();
                                  return MapEntry(
                                    s.substring(0, at).trim(),
                                    s.substring(at + 1).trim(),
                                  );
                                }),
                          ),
                        ),
                      );
                    } catch (_) {
                      setState(
                        () => error = zh
                            ? '请检查名称、重量与片数'
                            : 'Check name, weights and quantities',
                      );
                    }
                  },
                  child: Text(zh ? '保存并使用' : 'Save and use'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, 'standard'),
                  child: Text(zh ? '清空场馆，恢复标准配置' : 'Clear gyms & use defaults'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
