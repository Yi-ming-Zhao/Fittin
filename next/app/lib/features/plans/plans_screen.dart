/// The plan library: the active plan first, then every plan that can be started, all of
/// them or only the built-in or the lifter's own (1.6 `plan_library_screen.dart`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/scanner.dart';
import 'editor/editor_api.dart';
import 'plan_detail_screen.dart';
import 'plan_editor_screen.dart';
import 'plan_import_screen.dart';
import 'plan_scan_screen.dart';
import 'editor/editor_frame.dart' show RowOf, showRows;
import 'plan_table_screen.dart';
import 'plan_table_strings.dart';
import 'plan_words.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';

enum PlanFilter { all, builtin, custom }

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  PlanFilter _filter = PlanFilter.all;
  List<ProgramCard>? _programs;

  /// The program of the current run: its week is counted over all its blocks.
  ProgramView? _active;

  /// A new plan that was begun and not saved.
  DraftCard? _begun;
  Failure? _failure;
  int _version = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    if (app.homeVersion != _version) {
      _version = app.homeVersion;
      _load();
    }
  }

  Future<void> _load() async {
    final app = context.appRead;
    final version = _version;
    if (_failure != null) setState(() => _failure = null);
    // A failure the core explains is shown in the page, not as a passing message.
    final loaded = await app.attempt(() async {
      try {
        final programs = await app.core.programs();
        final active = programs.where((program) => program.active).firstOrNull;
        final view = active == null ? null : await app.core.program(active.id);
        final begun = (await app.core.drafts()).where((draft) => draft.id.isEmpty).firstOrNull;
        return (programs, view, begun, null);
      } on CoreFailed catch (error) {
        return (null, null, null, error.failure);
      }
    });
    if (loaded == null || !mounted || version != _version) return;
    setState(() {
      final (programs, active, begun, failure) = loaded;
      _failure = failure;
      if (programs == null) return;
      _programs = programs;
      _active = active;
      _begun = begun;
    });
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _open(ProgramCard program) => _push(PlanDetailScreen(id: program.id));

  /// The ways a plan comes in from outside.
  Future<void> _import() {
    final app = context.appRead;
    final s = app.s;
    return showRows(
      context,
      title: s.ps('getPlan'),
      rows: [
        if (canScan(app.device))
          RowOf(
            Icons.qr_code_scanner_rounded,
            s.ps('scanPlan'),
            () => _push(const PlanScanScreen()),
            key: const Key('plan-scan'),
            sub: s.ps('scanPlanSub'),
            more: true,
          ),
        RowOf(
          Icons.content_paste_rounded,
          s.ps('pastePlan'),
          () => _push(const PlanImportScreen()),
          key: const Key('plan-paste'),
          sub: s.ps('pastePlanSub'),
          more: true,
        ),
        RowOf(
          Icons.table_chart_outlined,
          PlanTableWords(s).title,
          () => _push(const PlanTableScreen()),
          key: const Key('plan-table'),
          sub: s.ps('tablePlanSub'),
          more: true,
        ),
      ],
    );
  }

  Future<void> _new() async {
    await openPlanEditor(context);
    // It may have been left before it was saved.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final programs = _programs;
    final failure = _failure;
    final List<Widget> content;
    if (failure != null) {
      content = [
        FittinCard(
          child: ErrorState(
            title: s.ps('errLibrary'),
            body: failureText(s, failure),
            onRetry: _load,
          ),
        ),
      ];
    } else if (programs == null) {
      content = [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: Space.cardGap),
          const SkeletonCard(lines: [0.24, 0.72, 0.94, 0.8, 0.6], height: 212),
        ],
      ];
    } else {
      content = _cards(app, programs);
    }
    return PageScaffold(
      children: [
        ScreenHeader(
          eyebrow: s.ps('libEyebrow'),
          title: s.ps('libTitle'),
          trailing: [
            GlassIconButton(
              key: const Key('plan-new'),
              icon: Icons.add_rounded,
              tooltip: s.ps('newPlan'),
              onPressed: _new,
            ),
            GlassIconButton(
              key: const Key('plan-import'),
              icon: Icons.download_rounded,
              tooltip: s.ps('getPlan'),
              onPressed: _import,
            ),
          ],
        ),
        FittinSegmented<PlanFilter>(
          key: const Key('plan-filter'),
          value: _filter,
          options: [
            (PlanFilter.all, s.ps('all')),
            (PlanFilter.builtin, s.ps('builtin')),
            (PlanFilter.custom, s.ps('custom')),
          ],
          onChanged: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: Space.x4),
        ...content,
      ],
    );
  }

  List<Widget> _cards(AppState app, List<ProgramCard> programs) {
    final s = app.s;
    final shown = [
      ...programs.where(
        (program) => switch (_filter) {
          PlanFilter.all => true,
          PlanFilter.builtin => program.builtin,
          PlanFilter.custom => !program.builtin,
        },
      ),
    ];
    // The active plan first; the others keep their order.
    final ordered = [
      ...shown.where((program) => program.active),
      ...shown.where((program) => !program.active),
    ];
    if (ordered.isEmpty) {
      final own = _filter == PlanFilter.custom;
      return [
        FittinCard(
          child: EmptyState(
            icon: Icons.layers_outlined,
            title: s.ps(own ? 'emptyCustomTitle' : 'emptyAllTitle'),
            body: s.ps(own ? 'emptyCustomBody' : 'emptyAllBody'),
            action: own ? s.ps('newPlan') : s.t('retry'),
            onAction: own ? _new : _load,
          ),
        ),
      ];
    }
    final run = app.home?.run;
    final active = _active;
    final begun = _begun;
    return [
      if (begun != null && _filter != PlanFilter.builtin) ...[
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('plan-begun'),
              icon: Icons.edit_note_rounded,
              label: begun.name.trim().isEmpty ? s.ps('newPlan') : begun.name,
              sub: s.ps('begun'),
              onTap: _new,
            ),
          ],
        ),
        const SizedBox(height: Space.cardGap),
      ],
      for (final (i, program) in ordered.indexed) ...[
        if (i > 0) const SizedBox(height: Space.cardGap),
        if (program.active && run != null && active != null && active.program.id == program.id)
          ActivePlanCard(program: active, run: run, onTap: () => _open(program))
        else
          PlanCard(program: program, onTap: () => _open(program)),
      ],
    ];
  }
}

/// The plan that is being trained: where it is, and what comes next.
class ActivePlanCard extends StatelessWidget {
  const ActivePlanCard({super.key, required this.program, required this.run, required this.onTap});

  final ProgramView program;
  final RunView run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final card = program.program;
    final week = runWeek(program, run);
    final next = run.nextDay == null
        ? null
        : run.days.where((day) => day.day == run.nextDay).firstOrNull;
    final done = run.days.where((day) => day.done).length;
    final share = run.finished
        ? 1.0
        : (week - 1 + (run.days.isEmpty ? 0 : done / run.days.length)) / card.weeks;
    final line = run.finished
        ? null
        : next == null
        ? s.ps('weekDone')
        : s.ps('nextDay', {'day': next.name});
    return FittinCard(
      key: Key('plan-${card.id}'),
      onTap: onTap,
      selected: true,
      glow: true,
      padding: const EdgeInsets.all(Space.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ActiveMark(
            run.finished ? s.ps('activeDone') : s.ps('activeWeek', {'i': week, 'n': card.weeks}),
          ),
          const SizedBox(height: Space.x2),
          _Title(card.name),
          const SizedBox(height: Space.x5),
          ProgressStrip(value: share),
          if (line != null) ...[
            const SizedBox(height: Space.x3),
            Row(
              children: [
                Expanded(
                  child: Text(line, style: type.body.copyWith(color: t.fg)),
                ),
                if (next != null) ...[
                  const SizedBox(width: Space.x2),
                  Text(
                    s.ps('minutes', {'n': next.minutes}),
                    style: type.label.copyWith(color: t.fgMuted),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: Space.x5),
          const PlanDivider(),
          const SizedBox(height: Space.x4),
          PlanStats(program: card),
        ],
      ),
    );
  }
}

/// A plan that can be started.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.program, required this.onTap});

  final ProgramCard program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return FittinCard(
      key: Key('plan-${program.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(Space.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(s.ps(program.builtin ? 'builtin' : 'custom')),
          const SizedBox(height: Space.x2),
          _Title(program.name),
          if (program.description.isNotEmpty) ...[
            const SizedBox(height: Space.x3),
            Text(
              program.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.type.body.copyWith(color: t.fgDim),
            ),
          ],
          if (program.dayNames.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final name in program.dayNames.take(3)) HairTag(name)],
            ),
          ],
          const SizedBox(height: Space.x5),
          PlanStats(program: program),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(name, style: context.type.title)),
      const SizedBox(width: Space.x3),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Icon(Icons.chevron_right_rounded, size: 22, color: context.tokens.fgMuted),
      ),
    ],
  );
}
