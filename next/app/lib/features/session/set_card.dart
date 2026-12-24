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
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'rest.dart';
import 'session_screen.dart';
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
    this.last,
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

  /// The set whose end started the rest.
  final Found? last;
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
    final set = found.set;
    final offer = state.offer?.set == set.id ? state.offer : null;
    final pad = compact ? Space.x4 : Space.card;
    final gap = compact ? Space.x2 : Space.x3;
    final draws = _drawing(context, 0) != null;
    final stage = _Stage(
      state: state,
      found: found,
      small: rest != null,
      drawing: low ? null : (room) => _drawing(context, room),
    );
    final region = _region(context, compact: compact);
    // A machine has nothing to draw: the numbers get the room instead. A low card has none
    // to give.
    final spread = !low && !compact && !draws;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, compact ? Space.x1 : Space.x3, pad, compact ? 14 : pad),
      child: Column(
        mainAxisSize: low ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: compact ? 44 : Targets.min,
            child: rest != null
                ? RestHead(rest: rest!, over: restOver)
                : _Head(state: state, found: found),
          ),
          if (dock)
            const SizedBox.shrink()
          else if (low || spread)
            stage
          else
            Expanded(child: stage),
          if (spread) const Spacer() else SizedBox(height: dock ? 0 : Space.x1),
          _weight(context),
          SizedBox(height: compact ? Space.x1 : Space.x2),
          _reps(context),
          if (spread) const Spacer() else SizedBox(height: gap),
          if (region != null) ...[
            // The offer stands over the region, which keeps its room: the weight is being
            // tapped just above it, so nothing may move.
            Stack(
              children: [
                Visibility(
                  visible: offer == null,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: region,
                ),
                if (offer != null)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        height: compact ? Targets.gym : 124,
                        child: compact
                            ? _OfferRow(state: state, offer: offer)
                            : _OfferPanel(state: state, offer: offer),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: gap),
          ],
          _actions(context, found.entry, set),
        ],
      ),
    );
  }

  /// What stands between the reps and Done: the RPE of this set, or while a rest is shown
  /// the RPE of the set just done and what the rest can do. Warm-ups have no RPE.
  Widget? _region(BuildContext context, {required bool compact}) {
    final set = found.set;
    if (rest != null) {
      final last = this.last;
      return _RestRegion(
        state: state,
        last: last == null || last.set.role is RoleWarmup ? null : last,
        name: last?.entry.id != found.entry.id,
        over: restOver,
        compact: compact,
      );
    }
    if (set.role is RoleWarmup) return null;
    if (compact) {
      return SlotButton(
        key: const Key('rpe-pill'),
        label: context.s.ss('rpePill', {'v': rpe == null ? '—' : number(rpe!)}),
        accent: rpe != null,
        onPressed: () => state.pickRpe(set.id),
      );
    }
    return RpeChips(
      value: rpe,
      cellHeight: Targets.gym,
      onChanged: (value) => state.chooseRpe(set.id, value),
      onMore: () => state.pickRpe(set.id),
    );
  }

  /// The equipment, or null for a machine and for a weight whose plates are not known.
  /// It is drawn small under 128 px of [room], and the dumbbell larger from 190 px on.
  Widget? _drawing(BuildContext context, double room) {
    final compact = room < 128;
    final set = found.set;
    final weight = state.weightOf(set);
    switch (equipmentOf(found.entry, set)) {
      case Equipment.barbell || Equipment.plates:
        final plates = shownPlates(set);
        return plates == null ? null : PlateBar(plates: plates, compact: compact);
      case Equipment.dumbbell:
        return weight == null
            ? null
            : DumbbellGlyph(
                weight: number(weight.value),
                unit: unitText(weight.unit),
                large: room >= 190,
              );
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

/// The pill, what else there is to say about the set, and what it was last time.
class _Head extends StatelessWidget {
  const _Head({required this.state, required this.found});

  final SessionState state;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final role = roleText(s, found.entry, found.set);
    final last = lastDone(found.entry, found.set);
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
    final Widget right;
    if (last != null) {
      final text = s.ss('lastShort', {'what': shortDone(last, timed: isTimed(found.set))});
      right = Pressable(
        key: const Key('last-time'),
        onTap: () => state.showLastTimeOf(found.entry.id),
        haptic: Haptic.selection,
        overlay: false,
        pressedScale: 0.97,
        tooltip: s.ss('lastTitle'),
        semanticLabel: text,
        excludeChildSemantics: true,
        child: SizedBox(
          height: Targets.min,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: type.label.copyWith(
                  color: t.fgMuted,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ),
          ),
        ),
      );
    } else if (state.showHint && role == null) {
      right = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          s.ss('gestureHint'),
          key: const Key('gesture-hint'),
          style: type.label.copyWith(color: t.fgMuted),
        ),
      );
    } else {
      right = const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          // The pill keeps its words on one line however large the text is.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
            child: FittedBox(fit: BoxFit.scaleDown, child: pill),
          ),
          if (role != null) ...[
            const SizedBox(width: Space.x2 + 2),
            Flexible(
              flex: last == null ? 1 : 0,
              child: Text(
                role,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(color: t.fgDim),
              ),
            ),
          ],
          const SizedBox(width: Space.x2),
          Expanded(child: right),
        ],
      ),
    );
  }
}

/// While a rest is shown: how hard the set just done was, and what the rest can do. Only
/// after a set does a lifter know how hard it was.
class _RestRegion extends StatelessWidget {
  const _RestRegion({
    required this.state,
    required this.last,
    required this.name,
    required this.over,
    required this.compact,
  });

  final SessionState state;
  final Found? last;

  /// The set belongs to another exercise than the one shown: say which.
  final bool name;
  final bool over;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final actions = RestActions(over: over);
    final set = last?.set;
    final done = set?.done;
    if (last == null || set == null || done == null) return actions;
    final rpe = done.rpe;
    final numbers = shortDone(
      DoneSet(weight: done.weight, reps: done.reps),
      timed: isTimed(set),
    );
    final what = name ? '${last!.entry.exercise.name} $numbers' : numbers;
    if (compact) {
      return Column(
        children: [
          SlotButton(
            key: const Key('rpe-last'),
            label: rpe == null
                ? s.ss('rpeAskShort', {'what': numbers})
                : '$numbers · RPE ${number(rpe)}',
            accent: rpe != null,
            onPressed: () => state.pickRpe(set.id),
          ),
          const SizedBox(height: 6),
          actions,
        ],
      );
    }
    final meaning = rpe == null
        ? null
        : rpeValues.contains(rpe)
        ? s.t('rpe${number(rpe).replaceAll('.', '_')}')
        : s.t('rpeLow');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              flex: 3,
              child: Text(
                meaning == null ? s.ss('rpeAsk') : 'RPE ${number(rpe!)} · $meaning',
                key: const Key('rpe-last-label'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(color: meaning == null ? t.fgDim : t.fg),
              ),
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              flex: 2,
              child: Text(
                what,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: type.label.copyWith(
                  color: t.fgMuted,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        RpeChips(
          key: const Key('rpe-last'),
          header: false,
          value: rpe,
          cellHeight: Targets.gym,
          onChanged: (value) => state.chooseRpe(set.id, value),
          onMore: () => state.pickRpe(set.id),
        ),
        const SizedBox(height: Space.x2),
        actions,
      ],
    );
  }
}

/// What the plan asks for, and the equipment, directly on the card.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.state,
    required this.found,
    required this.drawing,
    required this.small,
  });

  final SessionState state;
  final Found found;

  /// The drawing for a height; null (or a null answer) when there is none.
  final Widget? Function(double room)? drawing;

  /// Small whatever the room: a rest needs it.
  final bool small;

  /// The lifter's numbers are not what the plan asks for.
  bool get _differs {
    final set = found.set;
    final planned = set.planned;
    if (planned == null) return false;
    final target = targetWeight(planned.target), weight = state.weightOf(set);
    if (target != null && (weight == null || !sameWeight(weight, target))) return true;
    final reps = state.repsOf(set);
    if (reps == null) return false;
    return switch (planned.reps) {
      RepsFixed(reps: final n) => reps != n,
      RepsRange(:final min, :final max) => reps < min || reps > max,
      RepsAmrap(:final min) => reps < min,
      RepsSeconds(:final seconds) => reps != seconds,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final set = found.set;
    final differs = _differs;
    final plan = set.planned == null
        ? null
        : Pressable(
            key: const Key('prescribed'),
            onTap: () => state.showWhyOf(set.id),
            haptic: Haptic.selection,
            overlay: false,
            pressedScale: 0.98,
            tooltip: s.t('whyWeight'),
            semanticLabel: '${s.ss('prescribed')} ${planShort(set)}. ${s.t('whyWeight')}',
            excludeChildSemantics: true,
            child: SizedBox(
              height: 40,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${s.ss('prescribed')} ',
                        style: type.label.copyWith(color: differs ? t.fgDim : t.fgMuted),
                      ),
                      Text(
                        planShort(set),
                        style: type.label.copyWith(
                          color: differs ? t.accent : t.fgMuted,
                          fontWeight: differs ? FontWeight.w600 : FontWeight.w500,
                          fontFeatures: type.numInline.fontFeatures,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.info_outline_rounded, size: 15, color: t.fgMuted),
                    ],
                  ),
                ),
              ),
            ),
          );
    if (drawing?.call(0) == null) return _bounded(plan ?? const SizedBox.shrink(), plan != null);
    return LayoutBuilder(
      builder: (context, box) {
        // With room for one of them, the plates to load matter more than a plan that the
        // numbers below repeat.
        final showPlan =
            plan != null && (box.maxHeight >= 40 + 58 || differs || box.maxHeight < 50);
        final room = box.maxHeight - (showPlan ? 40 : 0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showPlan && box.maxHeight >= 40) plan,
            if (room >= 50)
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Center(child: drawing!(small ? 0 : room)),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// [child] where it fits, nothing where it does not.
  static Widget _bounded(Widget child, bool any) => !any
      ? child
      : LayoutBuilder(
          builder: (context, box) => !box.hasBoundedHeight || box.maxHeight >= 40
              ? Align(alignment: Alignment.topCenter, heightFactor: 1, child: child)
              : const SizedBox.shrink(),
        );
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
