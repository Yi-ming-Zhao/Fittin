/// What stands on the set card (DESIGN.md §4.3): which set it is, the plan and last time
/// with the equipment loaded, the weight, the reps, the RPE, Done and Skip. Everything
/// between two sets is in the lower half of the screen and 56 px tall.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'rest.dart';
import 'session_logic.dart';
import 'session_screen.dart';
import 'session_sheets.dart';
import 'session_strings.dart';
import 'slot_button.dart';

/// The pill of a set: "SET 4 / 6", "WARM-UP 1 / 3", "TOP SET", "BACK-OFF 2 / 3". A work set
/// is counted among all sets, as the header and the rail count it.
String pillText(Strings s, EntryView entry, SetView set) {
  final kind = kindOf(entry, set);
  final (i, n) = placeOf(entry, set);
  if (kind == SetKind.work) {
    final at = entry.sets.indexWhere((other) => other.id == set.id) + 1;
    return s.ss('pillSet', {'i': at, 'n': entry.sets.length});
  }
  return switch (kind) {
    SetKind.warm => s.ss('pillWarm', {'i': i, 'n': n}),
    SetKind.back => s.ss('pillBack', {'i': i, 'n': n}),
    _ => n > 1 ? s.ss('pillTopN', {'i': i, 'n': n}) : s.ss('pillTop'),
  };
}

/// What the pill does not say: "Done", "AMRAP", "Back-off −10 %", "Optional", or "Work" in
/// an exercise that has other sets too.
String? roleText(Strings s, EntryView entry, SetView set) {
  if (set.done != null) return s.ss('roleDone');
  if (isSkipped(set)) return s.ss('roleSkipped');
  final planned = set.planned;
  if (planned?.reps is RepsAmrap) return s.ss('roleAmrap');
  if (planned?.optional ?? false) return s.ss('roleOptional');
  if (set.backOff != null) {
    final less = (1 - set.backOff!) * 100;
    return less > 0.05 ? s.ss('roleBack', {'pct': number1(less)}) : null;
  }
  if (kindOf(entry, set) == SetKind.work && entry.sets.any((one) => one.role is RoleWarmup)) {
    return s.ss('roleWork');
  }
  return null;
}

/// "102.5 kg × 5 @8" as the plan has it, or what it asks for without a weight.
String planShort(SetView set) {
  final planned = set.planned!;
  final weight = targetWeight(planned.target);
  final rpe = planned.rpe == null ? '' : ' @${number(planned.rpe!)}';
  final reps = repsText(planned.reps);
  if (weight == null) return planned.reps is RepsSeconds ? reps : '× $reps$rpe';
  return '${number(weight.value)} × $reps$rpe';
}

class SetCardBody extends StatelessWidget {
  const SetCardBody({
    super.key,
    required this.state,
    required this.view,
    required this.found,
    required this.rpe,
    required this.rest,
    required this.restOver,
    required this.onDone,
    required this.onSkip,
    this.dock = false,
  });

  final SessionState state;
  final WorkoutView view;
  final Found found;
  final double? rpe;
  final RestTimer? rest;
  final bool restOver;
  final VoidCallback onDone;
  final VoidCallback onSkip;

  /// Under the classic list: as low as it can be, without the drawing.
  final bool dock;

  @override
  Widget build(BuildContext context) {
    if (dock) {
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: _body(context, compact: true, low: true),
      );
    }
    // The numbers are large already; very large text would leave no room for the drawing.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxHeight < 560;
          final low = box.maxHeight < 390;
          final body = _body(context, compact: compact, low: low);
          return low ? SingleChildScrollView(child: body) : body;
        },
      ),
    );
  }

  Widget _body(BuildContext context, {required bool compact, required bool low}) {
    final entry = found.entry, set = found.set;
    final offer = state.offer?.set == set.id ? state.offer : null;
    final resting = rest != null && !restOver;
    final pad = compact ? Space.x4 : Space.card;
    final gap = compact ? Space.x2 : Space.x3;
    final draws = _drawing(context, compact: true) != null;
    final stage = _Stage(
      state: state,
      found: found,
      drawing: low ? null : (small) => _drawing(context, compact: small),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, compact ? Space.x2 : Space.x3, pad, pad),
      child: Column(
        mainAxisSize: low ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: Targets.min,
            child: rest != null
                ? RestHead(
                    rest: rest!,
                    over: restOver,
                    menu: _SetMenu(state: state, set: found.set),
                  )
                : _Head(state: state, view: view, found: found),
          ),
          SizedBox(height: compact ? 2 : Space.x1),
          if (dock)
            const SizedBox.shrink()
          else if (low || !draws)
            stage
          else
            Expanded(child: stage),
          if (!low && !draws) const Spacer() else SizedBox(height: dock ? 0 : gap),
          _weight(context),
          SizedBox(height: compact ? Space.x1 : Space.x2),
          _reps(context),
          if (!low && !draws) const Spacer() else SizedBox(height: gap),
          if (compact)
            SizedBox(
              height: Targets.gym,
              child: offer != null
                  ? _OfferRow(state: state, offer: offer)
                  : Row(
                      children: [
                        Expanded(child: _rpePill(context)),
                        if (resting) ...[
                          const SizedBox(width: Space.x2),
                          const Expanded(flex: 2, child: RestActions()),
                        ],
                      ],
                    ),
            )
          else
            // The chips keep their room while something else stands there, so nothing
            // moves under the thumb when a rest ends.
            Stack(
              children: [
                Visibility(
                  visible: offer == null && !resting,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: RpeChips(
                    value: rpe,
                    cellHeight: Targets.gym,
                    onChanged: (value) => state.chooseRpe(set.id, value),
                    onMore: () => state.pickRpe(set.id),
                  ),
                ),
                if (offer != null)
                  Positioned.fill(
                    child: _OfferPanel(state: state, offer: offer),
                  )
                else if (resting)
                  Positioned.fill(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _rpePill(context),
                        const SizedBox(height: Space.x2),
                        const RestActions(),
                      ],
                    ),
                  ),
              ],
            ),
          SizedBox(height: gap),
          _actions(context, entry, set),
        ],
      ),
    );
  }

  /// The equipment, or null for a machine and for a weight whose plates are not known.
  Widget? _drawing(BuildContext context, {required bool compact}) {
    final set = found.set;
    final weight = state.weightOf(set);
    switch (equipmentOf(found.entry, set)) {
      case Equipment.barbell || Equipment.plates:
        final plates = shownPlates(set);
        return plates == null ? null : PlateBar(plates: plates, compact: compact);
      case Equipment.dumbbell:
        return weight == null
            ? null
            : DumbbellGlyph(weight: number(weight.value), unit: unitText(weight.unit));
      case Equipment.bodyweight:
        return BodyweightGlyph(
          added: weight == null ? null : number(weight.value),
          unit: unitText(weight?.unit ?? state.app.unit),
        );
      case Equipment.machine:
        return null;
    }
  }

  Widget _weight(BuildContext context) {
    final s = context.s;
    final set = found.set;
    final weight = state.weightOf(set);
    final bodyweight = equipmentOf(found.entry, set) == Equipment.bodyweight;
    if (weight == null && !bodyweight) {
      return SizedBox(
        height: 72,
        child: Center(
          child: SlotButton(
            key: const Key('enter-weight'),
            label: s.ss('enterWeight'),
            icon: Icons.edit_rounded,
            accent: true,
            height: 60,
            onPressed: () => state.typeWeight(set.id),
          ),
        ),
      );
    }
    return FittinStepper(
      key: const Key('weight-row'),
      value: weight == null
          ? s.ss('bw')
          : bodyweight
          ? '+${number(weight.value)}'
          : number(weight.value),
      unit: weight == null ? null : unitText(weight.unit),
      minusLabel: s.t('lessWeight'),
      plusLabel: s.t('moreWeight'),
      valueLabel: s.t('typeWeight'),
      onMinus: weight == null ? null : () => state.stepWeight(set.id, const PickLighter()),
      onPlus: () => state.stepWeight(set.id, const PickHeavier()),
      onTapValue: () => state.typeWeight(set.id),
    );
  }

  Widget _reps(BuildContext context) {
    final s = context.s;
    final set = found.set;
    final timed = isTimed(set);
    final reps = state.repsOf(set);
    final planned = set.planned?.reps;
    return FittinStepper(
      key: const Key('reps-row'),
      size: NumSize.stat,
      prefix: timed ? null : '×',
      // Without an aim the plan stands there, quieter: nothing is counted yet.
      value: reps?.toString() ?? (planned == null ? '—' : repsText(planned).replaceAll(' s', '')),
      dim: reps == null,
      unit: timed ? s.ss('secsUnit') : null,
      minusLabel: s.t(timed ? 'lessTime' : 'fewerReps'),
      plusLabel: s.t(timed ? 'moreTime' : 'moreReps'),
      valueLabel: s.t(timed ? 'typeTime' : 'typeReps'),
      onMinus: reps == 0 ? null : () => state.stepReps(set.id, -1),
      onPlus: () => state.stepReps(set.id, 1),
      onTapValue: () => state.typeReps(set.id),
    );
  }

  Widget _rpePill(BuildContext context) => SlotButton(
    key: const Key('rpe-pill'),
    label: context.s.ss('rpePill', {'v': rpe == null ? '—' : number(rpe!)}),
    accent: rpe != null,
    onPressed: () => state.pickRpe(found.set.id),
  );

  Widget _actions(BuildContext context, EntryView entry, SetView set) {
    final s = context.s;
    if (set.done != null) {
      final last = state.neighbourOf(1) == null;
      return PrimaryButton(
        key: const Key('next-set'),
        height: 64,
        label: s.ss('nextSetShort'),
        icon: Icons.arrow_forward_rounded,
        haptic: Haptic.none,
        onPressed: last ? null : onDone,
      );
    }
    return Row(
      children: [
        Expanded(
          flex: 7,
          child: PrimaryButton(
            key: const Key('done'),
            height: 64,
            label: s.ss('doneSet'),
            icon: Icons.check_rounded,
            haptic: Haptic.none,
            onPressed: onDone,
          ),
        ),
        const SizedBox(width: Space.x2),
        Expanded(
          flex: 3,
          child: isSkipped(set)
              ? SlotButton(
                  key: const Key('unskip'),
                  height: 64,
                  label: s.t('undo'),
                  semanticLabel: s.t('unskipEx'),
                  onPressed: () => state.unskipSet(set.id),
                )
              : SlotButton(
                  key: const Key('skip'),
                  height: 64,
                  label: s.ss('skipSet'),
                  semanticLabel: s.ss('skipSetLong'),
                  onPressed: onSkip,
                ),
        ),
      ],
    );
  }
}

/// The pill, what else there is to say about the set, and its menu.
class _Head extends StatelessWidget {
  const _Head({required this.state, required this.view, required this.found});

  final SessionState state;
  final WorkoutView view;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final role = roleText(s, found.entry, found.set);
    final done = found.set.done != null;
    final pill = Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(
          color: done ? t.success.withValues(alpha: 0.6) : t.accent.withValues(alpha: 0.7),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) ...[
            Icon(Icons.check_rounded, size: 14, color: t.success),
            const SizedBox(width: 4),
          ],
          Text(
            pillText(s, found.entry, found.set),
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
            style: type.label.copyWith(
              fontSize: 12,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: type.zh ? 0 : 0.9,
              color: t.fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          // The pill keeps its words on one line however large the text is.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: (box.maxWidth - 72).clamp(0, double.infinity)),
            child: FittedBox(fit: BoxFit.scaleDown, child: pill),
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: role != null
                ? Text(
                    role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.label.copyWith(color: t.fgDim),
                  )
                : state.showHint
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      s.ss('gestureHint'),
                      key: const Key('gesture-hint'),
                      style: type.label.copyWith(color: t.fgMuted),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          _SetMenu(state: state, set: found.set),
        ],
      ),
    );
  }
}

/// The ⋯ of the set.
class _SetMenu extends StatelessWidget {
  const _SetMenu({required this.state, required this.set});

  final SessionState state;
  final SetView set;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return Pressable(
      onTap: () => showSetMenu(context, state, set.id),
      overlay: false,
      pressedScale: 0.92,
      haptic: Haptic.selection,
      tooltip: s.t('setOptions'),
      semanticLabel: s.t('setOptions'),
      excludeChildSemantics: true,
      child: SizedBox(
        width: 40,
        height: Targets.min,
        child: Align(
          alignment: Alignment.centerRight,
          child: Icon(Icons.more_horiz_rounded, size: 22, color: t.fgDim),
        ),
      ),
    );
  }
}

/// The box the bar lies in (1.6): on top what the plan asks for next to what was done last
/// time, below it the equipment.
class _Stage extends StatelessWidget {
  const _Stage({required this.state, required this.found, required this.drawing});

  final SessionState state;
  final Found found;

  /// The drawing in its full or small size; null (or a null answer) when there is none.
  final Widget? Function(bool compact)? drawing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final set = found.set;
    final planned = set.planned;
    final last = lastDone(found.entry, set);
    final cells = [
      if (planned != null)
        _Fact(
          key: const Key('prescribed'),
          caps: s.ss('prescribed'),
          text: planShort(set),
          icon: Icons.info_outline_rounded,
          tooltip: s.t('whyWeight'),
          onTap: () => state.showWhyOf(set.id),
        ),
      if (last != null)
        _Fact(
          key: const Key('last-time'),
          caps: s.ss('lastCaps'),
          text: shortDone(last, timed: isTimed(set)),
          tooltip: s.ss('lastTitle'),
          onTap: () => state.showLastTimeOf(found.entry.id),
        ),
    ];
    final strip = cells.isEmpty
        ? null
        : Row(
            children: [
              for (var i = 0; i < cells.length; i++) ...[
                if (i > 0) Container(width: hairline(context), height: 28, color: t.divider),
                Expanded(child: cells[i]),
              ],
            ],
          );
    if (strip == null && drawing?.call(true) == null) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: t.borderHi.withValues(alpha: 0.5), width: hairline(context)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.surfaceHi.withValues(alpha: 0.55), t.bgDeep.withValues(alpha: 0.35)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (!box.hasBoundedHeight || drawing?.call(true) == null) {
            return strip ?? const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?strip,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, rest) {
                    if (rest.maxHeight < 44) return const SizedBox.shrink();
                    final small = rest.maxHeight < 136;
                    return Padding(
                      padding: EdgeInsets.fromLTRB(
                        Space.x3,
                        strip == null ? Space.x2 : 0,
                        Space.x3,
                        Space.x2,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: rest.maxWidth - 2 * Space.x3,
                            child: Center(child: drawing!(small)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "PRESCRIBED" over "102.5 × 5 @8".
class _Fact extends StatelessWidget {
  const _Fact({
    super.key,
    required this.caps,
    required this.text,
    required this.tooltip,
    required this.onTap,
    this.icon,
  });

  final String caps;
  final String text;
  final String tooltip;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.97,
      tooltip: tooltip,
      semanticLabel: '$caps $text. $tooltip',
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      caps,
                      style: type.eyebrow.copyWith(
                        fontSize: type.zh ? 12 : 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: type.zh ? 0 : 1.4,
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 4),
                      Icon(icon, size: 13, color: t.fgMuted),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: type.numInline.copyWith(fontSize: 16, color: t.fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _offerText(Strings s, Offer offer) => s.n('offer', offer.ids.length);

/// "Also change the 3 remaining sets like this one?" where the chips are.
class _OfferPanel extends StatelessWidget {
  const _OfferPanel({required this.state, required this.offer});

  final SessionState state;
  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = context.type;
    return Column(
      key: const Key('offer'),
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Center(
            child: Text(
              _offerText(s, offer),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: type.body,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: SlotButton(label: s.t('onlyThis'), onPressed: () => state.answerOffer(false)),
            ),
            const SizedBox(width: Space.x2),
            Expanded(
              child: SlotButton(
                accent: true,
                label: s.t('changeThem'),
                onPressed: () => state.answerOffer(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The same in one row, on a low card.
class _OfferRow extends StatelessWidget {
  const _OfferRow({required this.state, required this.offer});

  final SessionState state;
  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    return Row(
      key: const Key('offer'),
      children: [
        Expanded(
          child: Text(
            s.sn('offerShort', offer.ids.length),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type.label.copyWith(color: t.fg),
          ),
        ),
        const SizedBox(width: Space.x2),
        SizedBox(
          width: 104,
          child: SlotButton(
            accent: true,
            label: s.t('changeThem'),
            onPressed: () => state.answerOffer(true),
          ),
        ),
        Pressable(
          onTap: () => state.answerOffer(false),
          overlay: false,
          tooltip: s.t('onlyThis'),
          semanticLabel: s.t('onlyThis'),
          excludeChildSemantics: true,
          child: SizedBox.square(
            dimension: Targets.gym,
            child: Icon(Icons.close_rounded, size: 20, color: t.fgDim),
          ),
        ),
      ],
    );
  }
}

/// The card without a set to do: everything done, nothing left open, an exercise that is
/// empty or skipped, a workout without exercises.
class NoSetCard extends StatelessWidget {
  const NoSetCard({super.key, required this.state, required this.view});

  final SessionState state;
  final WorkoutView view;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final entry = state.shownEntry;
    final done = doneCount(view);
    final Widget content;
    if (entry == null) {
      content = EmptyState(
        icon: Icons.fitness_center_rounded,
        title: s.ss('emptyWorkoutTitle'),
        body: s.ss('emptyWorkoutBody'),
        action: s.t('addExercise'),
        onAction: state.addExercise,
        primary: true,
      );
    } else if (entry.skipped && openCount(view) > 0) {
      content = EmptyState(
        icon: Icons.redo_rounded,
        title: s.ss('skippedExerciseTitle', {'name': entry.exercise.name}),
        body: s.ss('skippedExerciseBody'),
        action: s.t('unskipEx'),
        onAction: () => state.skipExercise(entry.id),
      );
    } else if (entry.sets.isEmpty) {
      content = EmptyState(
        icon: Icons.playlist_add_rounded,
        title: s.ss('emptyExerciseTitle', {'name': entry.exercise.name}),
        body: s.ss('emptyExerciseBody'),
        action: s.t('addSet'),
        onAction: () => state.addSet(entry.id),
        primary: true,
      );
    } else {
      final left = notDoneCount(view);
      content = EmptyState(
        icon: left == 0 ? Icons.done_all_rounded : Icons.check_rounded,
        iconColor: left == 0 ? t.success : null,
        title: s.ss(left == 0 ? 'allDoneTitle' : 'nothingOpenTitle'),
        body: left == 0 ? s.sn('allDoneBody', done) : s.sn('nothingOpenBody', left),
        action: s.t('finishWorkout'),
        onAction: state.finish,
        primary: true,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x4),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(Radii.setCard),
        tint: t.borderHi,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
              child: Center(
                child: Padding(padding: const EdgeInsets.all(Space.x6), child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
