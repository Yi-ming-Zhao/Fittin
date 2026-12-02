import '../../domain/models/custom_exercise.dart';
import '../../domain/models/user_content.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/active_session_provider.dart';
import '../../application/auth_provider.dart';
import '../../application/sync_refresh_provider.dart';
import '../../data/private_file_export.dart';
import '../../domain/personal_training_file.dart';
import '../../data/set_clip.dart';
import '../../domain/models/workout_log.dart';
import '../../domain/set_clip_backup.dart';
import '../../domain/strength_archive.dart';
import 'history_table_import.dart';

class PersonalTrainingFiles extends ConsumerStatefulWidget {
  const PersonalTrainingFiles({super.key, required this.zh});
  final bool zh;
  @override
  ConsumerState<PersonalTrainingFiles> createState() => _FilesState();
}

class _FilesState extends ConsumerState<PersonalTrainingFiles> {
  bool busy = false;
  Future<void> run(String mode) async {
    if (busy) return;
    setState(() => busy = true);
    final owner = ref.read(currentUserIdProvider);
    final repo = ref.read(databaseRepositoryProvider);
    bool valid() => mounted && ref.read(currentUserIdProvider) == owner;
    final zh = widget.zh;
    var historyWritten = false;
    try {
      if (mode == 'import' || mode == 'restore') {
        final file = mode == 'restore'
            ? await selectHistoryBackup()
            : await openFile(
                acceptedTypeGroups: const [
                  XTypeGroup(
                    label: 'JSON',
                    extensions: ['json'],
                    mimeTypes: ['application/json'],
                    uniformTypeIdentifiers: ['public.json'],
                  ),
                ],
              );
        if (file == null || !valid()) return;
        if (await file.length() >
            (mode == 'restore' ? StrengthArchive.limit : 32 * 1024 * 1024)) {
          throw const FormatException();
        }
        final bytes = await file.readAsBytes();
        final archive = mode == 'restore'
            ? StrengthArchive.decode(bytes)
            : null;
        final bundle = PersonalTrainingFile.readBundle(
          archive?.history ?? utf8.decode(bytes),
        );
        final attachments = archive?.media.length ?? 0;
        final logs = bundle.logs;
        if (!mounted || !valid()) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(zh ? '导入训练历史？' : 'Import strength history?'),
            content: Text(
              zh
                  ? '共 ${logs.length} 次训练、${bundle.definitions.length} 个自定义动作、$attachments 段视频。重复记录跳过，不改变当前计划。'
                  : '${logs.length} workouts, ${bundle.definitions.length} custom exercises and $attachments clips. Duplicates are skipped; your current plan is unchanged.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(zh ? '取消' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(zh ? '导入' : 'Import'),
              ),
            ],
          ),
        );
        if (ok != true || !valid()) return;
        var added = 0, restored = 0, existingMedia = 0, mismatched = 0;
        final destinations = <String, WorkoutLog>{};
        await repo.trainingTransaction(() async {
          final ids = <String, String>{};
          for (final d in bundle.definitions) {
            if (!valid()) throw StateError('Account changed');
            final current = await repo.fetchUserContentOfKind(
              d.id,
              kind: UserContentKind.customExercise,
              ownerUserId: owner,
            );
            if (current != null &&
                jsonEncode(
                      CustomExerciseDefinition.fromJson(
                        current.payload,
                      ).toJson(),
                    ) ==
                    jsonEncode(d.toJson())) {
              ids[d.id] = d.id;
              continue;
            }
            final id = PersonalTrainingFile.importedExerciseId(d, owner);
            ids[d.id] = id;
            final existing = await repo.fetchUserContentOfKind(
              id,
              kind: UserContentKind.customExercise,
              ownerUserId: owner,
              includeDeleted: true,
            );
            if (existing == null) {
              await repo.saveUserContent(
                UserContentDocument(
                  id: id,
                  kind: UserContentKind.customExercise,
                  ownerUserId: owner,
                  payload: {...d.toJson(), 'id': id},
                ),
              );
            }
          }
          for (final l in logs) {
            if (!valid()) throw StateError('Account changed');
            final original = await repo.fetchWorkoutLogById(
              l.logId,
              ownerUserId: owner,
            );
            if (original != null) {
              if (original == l) destinations[l.logId] = original;
              continue;
            }
            final copy = PersonalTrainingFile.detached(l, owner).copyWith(
              exercises: [
                for (final e in l.exercises)
                  e.copyWith(
                    exerciseDefinitionId:
                        ids[e.exerciseDefinitionId] ?? e.exerciseDefinitionId,
                  ),
              ],
            );
            final prior = await repo.fetchWorkoutLogById(
              copy.logId,
              ownerUserId: owner,
            );
            if (prior != null) {
              if (prior == copy) destinations[l.logId] = prior;
              continue;
            }
            destinations[l.logId] = copy;
            await repo.logWorkout(copy, ownerUserId: owner);
            added++;
          }
          if (!valid()) throw StateError('Account changed');
        });
        if (!mounted || !valid()) return;
        ref.read(syncRefreshProvider.notifier).state++;
        historyWritten = true;
        for (final item
            in archive?.media.entries ??
                const <MapEntry<ClipSlot, Uint8List>>[]) {
          if (!valid()) return;
          final dest = destinations[item.key.log];
          if (dest == null ||
              await repo.fetchWorkoutLogById(dest.logId, ownerUserId: owner) !=
                  dest) {
            mismatched++;
            continue;
          }
          final id = localSetClipId(
            owner,
            dest.logId,
            item.key.slot,
            item.key.set,
          );
          if (await hasSetClip(id)) {
            existingMedia++;
            continue;
          }
          final clip = SetClipBackup.decode(item.value);
          if (!valid()) return;
          await saveSetClip(
            id,
            XFile.fromData(clip.video, mimeType: clip.mime),
            notes: clip.notes,
            marks: clip.marks,
          );
          restored++;
        }
        if (!mounted || !valid()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              archive == null
                  ? (zh ? '已导入 $added 次训练' : 'Imported $added workouts')
                  : (zh
                        ? '新增 $added 次训练，恢复 $restored 段视频，已有 $existingMedia 段；历史不同而跳过 $mismatched 段。'
                        : '$added workouts added; $restored clips restored, $existingMedia already present, $mismatched skipped due to changed history.'),
            ),
          ),
        );
      } else {
        final logs = await repo.fetchAllWorkoutLogs(ownerUserId: owner);
        if (!mounted || !valid()) return;
        final defs = mode == 'csv'
            ? <CustomExerciseDefinition>[]
            : [
                for (final d in await repo.fetchUserContents(
                  UserContentKind.customExercise,
                  ownerUserId: owner,
                ))
                  CustomExerciseDefinition.fromJson(d.payload),
              ];
        if (!mounted || !valid()) return;
        final data = mode == 'csv'
            ? '\uFEFF${PersonalTrainingFile.csv(logs)}'
            : PersonalTrainingFile.encode(logs, exercises: defs);
        if (mode == 'backup') {
          final slots = {
            for (final l in logs)
              for (final s in recordedClipSlots(l))
                localSetClipId(owner, s.log, s.slot, s.set): s,
          };
          final found = await storedClipIds(slots.keys.toSet());
          if (!mounted || !valid()) return;
          final yes = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(
                zh ? '备份力量历史和原片？' : 'Back up history and original clips?',
              ),
              content: Text(
                zh
                    ? '包含 ${logs.length} 次已保存训练和 ${found.length} 段本机原片及标注。文件未加密，得到文件的人可查看。单包最大 128 MiB，不包含当前草稿或身体日记。'
                    : 'Includes ${logs.length} saved workouts and ${found.length} local original clips with notes. The file is not encrypted. Limit: 128 MiB. Excludes active drafts and private body diaries.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(zh ? '取消' : 'Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(zh ? '备份' : 'Back up'),
                ),
              ],
            ),
          );
          if (yes != true || !valid()) return;
          final media = <ClipSlot, Uint8List>{};
          var remaining =
              StrengthArchive.limit -
              utf8.encode(data).length -
              StrengthArchive.header;
          for (final id in found) {
            if (!valid()) return;
            final clip = await backupSetClip(id, maxBytes: remaining);
            if (clip == null) throw StateError('Clip was removed');
            final file = clip.encode();
            remaining -= file.length;
            if (remaining < 0) throw const FormatException('Archive too large');
            media[slots[id]!] = file;
          }
          final bytes = StrengthArchive(data, media).encode();
          if (!mounted || !valid()) return;
          final box = context.findRenderObject() as RenderBox;
          await exportPrivateFile(
            bytes,
            'fittin-strength.fittinbackup',
            box.localToGlobal(Offset.zero) & box.size,
            mime: 'application/octet-stream',
            extension: 'fittinbackup',
          );
          return;
        }
        final box = context.findRenderObject() as RenderBox;
        await exportPrivateFile(
          Uint8List.fromList(utf8.encode(data)),
          'fittin-strength.$mode',
          box.localToGlobal(Offset.zero) & box.size,
          mime: mode == 'csv' ? 'text/csv' : 'application/json',
          extension: mode,
        );
      }
    } catch (_) {
      if (mounted && valid()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              historyWritten
                  ? (zh
                        ? '历史已保存。媒体恢复未完成，请重试同一文件；已有原片不会被覆盖。'
                        : 'History saved. Media recovery incomplete. Retry the same file; existing clips are not overwritten.')
                  : mode == 'backup'
                  ? (zh
                        ? '未生成备份。请检查空间；超过 128 MiB 时可分开导出 JSON 和逐组原片。'
                        : 'No archive created. Check storage; above 128 MiB export JSON and individual clips separately.')
                  : zh
                  ? '未完成，请检查文件格式和设备存储。'
                  : 'Could not finish. Check the file and device storage.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.zh ? '力量训练明细' : 'Strength history',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: busy
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HistoryTableImport(widget.zh),
                    ),
                  ),
            icon: const Icon(Icons.table_chart_outlined),
            label: Text(widget.zh ? '导入多年表格' : 'Import history tables'),
          ),
          for (final p in [
            ('csv', 'CSV'),
            ('json', 'JSON'),
            ('import', widget.zh ? '导入 JSON' : 'Import JSON'),
            ('backup', widget.zh ? '备份历史与视频' : 'Back up history and clips'),
            ('restore', widget.zh ? '恢复历史与视频' : 'Restore history and clips'),
          ])
            TextButton.icon(
              onPressed: busy ? null : () => run(p.$1),
              icon: Icon(
                p.$1 == 'import' ? Icons.file_open_outlined : Icons.ios_share,
              ),
              label: Text(p.$2),
            ),
        ],
      ),
    ],
  );
}
