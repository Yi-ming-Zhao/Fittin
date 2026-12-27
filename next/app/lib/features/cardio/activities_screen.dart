/// All activities: to start one, to choose one for a record, and to make one's own.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart';
import 'activity_editor_screen.dart';
import 'cardio_api.dart';
import 'cardio_editor_screen.dart';
import 'cardio_strings.dart';

class ActivitiesScreen extends StatefulWidget {
  /// [onStart]: a tap starts the activity.
  const ActivitiesScreen({super.key, required ValueChanged<CardioActivityView> this.onStart})
    : choosing = false;

  /// A tap closes the screen with the activity.
  const ActivitiesScreen.choose({super.key}) : onStart = null, choosing = true;

  /// A tap shows what can be done with it.
  const ActivitiesScreen.library({super.key}) : onStart = null, choosing = false;

  final ValueChanged<CardioActivityView>? onStart;
  final bool choosing;

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  List<CardioActivityView>? _all;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final all = await app.attempt(app.core.cardioActivities, retry: again(_load));
    if (!mounted) return;
    setState(() {
      _all = all ?? _all;
      _failed = all == null;
    });
  }

  void _tap(CardioActivityView activity) {
    if (widget.choosing) return Navigator.of(context).pop(activity);
    final start = widget.onStart;
    start == null ? _options(activity) : start(activity);
  }

  Future<void> _editor({CardioActivityView? old, CardioActivityView? copy}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActivityEditorScreen(
          id: old?.id ?? 'user-cardio:${newId()}',
          isNew: old == null,
          form: (old ?? copy)?.form,
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _delete(CardioActivityView activity) async {
    final app = context.appRead;
    final gone = await app.attempt(() async {
      await app.core.deleteCardioActivity(activity.id);
      return true;
    });
    if (gone == null || !mounted) return;
    await _load();
    app.say(
      CardioStrings(app.s).deleted,
      action: app.s.t('undo'),
      onAction: () async {
        await app.attempt(() => app.core.deleteCardioActivity(activity.id, deleted: false));
        if (mounted) await _load();
      },
    );
  }

  Future<void> _options(CardioActivityView activity) async {
    final w = CardioStrings(context.appRead.s);
    await showMenuSheet(
      context,
      eyebrow: w.needs([
        for (final field in activity.fields)
          if (field.required) w.metric(field.metric).toLowerCase(),
      ]),
      title: activity.name,
      lines: [
        if (widget.onStart != null) ...[
          menuLine(Icons.play_arrow_rounded, w.startNow, () => _tap(activity)),
          menuLine(
            Icons.keyboard_outlined,
            w.byHand,
            () => Navigator.of(context).push(
              MaterialPageRoute<bool>(builder: (_) => CardioEditorScreen.fresh(activity: activity)),
            ),
          ),
        ],
        menuLine(Icons.copy_rounded, w.copy, () => _editor(copy: activity)),
        if (activity.own) ...[
          menuLine(Icons.edit_outlined, w.edit, () => _editor(old: activity)),
          menuLine(Icons.delete_outline_rounded, w.delete, () => _delete(activity), danger: true),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final all = _all;
    final groups = <(String, List<CardioActivityView>)>[
      if (all != null) ...[
        (
          w.yours,
          [
            for (final one in all)
              if (one.own) one,
          ],
        ),
        (
          w.withRoute,
          [
            for (final one in all)
              if (!one.own && one.gps) one,
          ],
        ),
        (
          w.byClock,
          [
            for (final one in all)
              if (!one.own && !one.gps) one,
          ],
        ),
      ],
    ];
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          eyebrow: w.cardio,
          title: w.activitiesTitle,
          back: true,
          bottom: Space.x2,
          trailing: [
            GlassIconButton(
              key: const Key('new-activity'),
              icon: Icons.add_rounded,
              tooltip: w.newActivity,
              onPressed: _editor,
            ),
          ],
        ),
        if (all == null)
          _failed
              ? FittinCard(
                  child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
                )
              : const SkeletonCard(height: 480)
        else
          for (final (i, (title, activities)) in groups.indexed)
            if (activities.isNotEmpty) ...[
              SectionLabel(title, top: i == 0 ? Space.x4 : Space.section),
              RowGroup(
                children: [
                  for (final activity in activities)
                    SettingsRow(
                      key: Key('activity-${activity.id}'),
                      icon: cardioIcon(activity.icon),
                      label: activity.name,
                      onTap: () => _tap(activity),
                      trailing: IconButton(
                        key: Key('options-${activity.id}'),
                        constraints: const BoxConstraints(
                          minWidth: Targets.min,
                          minHeight: Targets.min,
                        ),
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          size: 22,
                          color: context.tokens.fgMuted,
                        ),
                        tooltip: w.optionsOf(activity.name),
                        onPressed: () => _options(activity),
                      ),
                    ),
                ],
              ),
            ],
      ],
    );
  }
}
