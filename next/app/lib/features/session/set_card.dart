/// What stands on the set card (DESIGN.md §4.3): which set it is and the rest, the plan and
/// last time, the equipment loaded, the numbers with their steppers, and the RPE. What to
/// do with the set is in the dock under it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_details.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'rest.dart';
import 'plates_sheet.dart';
import 'rest_sheet.dart';
import 'session_screen.dart';

/// The pill of a set: "SET 1 / 4", "WARM-UP 2 / 3".
String pillText(Strings s, EntryView entry, SetView set) {
  final (i, n) = placeOf(entry, set);
  return s.ss(set.role is RoleWarmup ? 'pillWarm' : 'pillSet', {'i': i, 'n': n});
}

/// What the pill does not say, when there is something: "AMRAP", "Back-off −10%",
/// "Top set", "Optional". A set that is done has a tick.
String? roleText(Strings s, EntryView entry, SetView set) {
  if (set.done != null) return null;
  if (isSkipped(set)) return s.ss('roleSkipped');
  final planned = set.planned;
  if (planned?.reps is RepsAmrap) return s.ss('roleAmrap');
  if (planned?.optional ?? false) return s.ss('roleOptional');
  final kind = kindOf(entry, set);
  if (set.backOff != null) {
    final less = (1 - set.backOff!) * 100;
    if (less > 0.05) return s.ss('roleBack', {'pct': number1(less)});
  }
  return kind == SetKind.top || kind == SetKind.back ? kindWord(s, kind) : null;
}

/// The lifter's numbers, [weight] and [reps], are not what the plan asks for.
bool differsFromPlan(SetView set, Weight? weight, int? reps) {
  final planned = set.planned;
  if (planned == null) return false;
  final target = targetWeight(planned.target);
  if (target != null && (weight == null || !sameWeight(weight, target))) return true;
  if (reps == null) return false;
  return switch (planned.reps) {
    RepsFixed(reps: final n) => reps != n,
    RepsRange(:final min, :final max) => reps < min || reps > max,
    RepsAmrap(:final min) => reps < min,
    RepsSeconds(:final seconds) => reps != seconds,
    _ => false,
  };
}

/// "102.5 kg × 5 @8" as the plan has it, or what it asks for without a weight.
/// With [hideRpe] "@—": the lifter rates the set before seeing what was planned.
String planShort(Strings s, SetView set, {bool hideRpe = false}) {
  final planned = set.planned!;
  final weight = targetWeight(planned.target);
  final rpe = planned.rpe == null ? '' : ' @${hideRpe ? '—' : number(planned.rpe!)}';
  final reps = repsText(s, planned.reps);
  final then = planned.drops.isEmpty
      ? ''
      : ' ${s.ss('dropsThen', {'what': dropsText(planned.drops)})}';
  if (weight == null) return planned.reps is RepsSeconds ? reps : '× $reps$rpe$then';
  return '${number(weight.value)} × $reps$rpe$then';
}

/// The glass of a set with 1.6's warm slope of light, its hairline (which takes the colour
/// of a gesture), the rest's ring and a gesture's stamp.
class SetFrame extends StatelessWidget {
  const SetFrame({super.key, required this.child, this.tint, this.rest, this.stamp});

  final Widget child;
  final Color? tint;
  final RestTimer? rest;
  final Widget? stamp;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const shape = BorderRadius.all(Radius.circular(Radii.setCard));
    return Stack(
      fit: StackFit.passthrough,
      children: [
        GlassSurface(
          floating: true,
          frosted: false,
          borderRadius: shape,
          tint: tint ?? t.borderHi,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  t.surfaceHi.withValues(alpha: 0.5),
                  t.surfaceSolid.withValues(alpha: 0.3),
                  t.bgDeep.withValues(alpha: 0.5),
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
            child: child,
          ),
        ),
        if (rest != null) Positioned.fill(child: RestRing(rest: rest!)),
        if (stamp != null) Positioned.fill(child: IgnorePointer(child: stamp!)),
      ],
    );
  }
}

class SetCardBody extends StatelessWidget {
  const SetCardBody({
    super.key,
    required this.state,
    required this.view,
    required this.found,
    required this.rest,
    required this.phase,
    this.panel = false,
  });

  final SessionState state;
  final WorkoutView view;
  final Found found;
  final RestTimer? rest;
  final RestPhase phase;

  /// Under the classic list: as low as it can be, without the plan and the drawing.
  final bool panel;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // The numbers are large already; very large text would leave no room for the drawing.
    maxScaleFactor: 1.3,
    child: panel
        ? _body(context, compact: true, low: true)
        : LayoutBuilder(
            builder: (context, box) {
              final low = box.maxHeight < 330;
              final body = _body(
                context,
                compact: box.maxHeight < 440,
                low: low,
                tight: box.maxHeight < 330 + Targets.min,
              );
              return low ? SingleChildScrollView(child: body) : body;
            },
          ),
  );

  /// [tight]: no room for the plan and "Same as last set" both. The lifter has left the plan
  /// then, so the last set is what counts.
  Widget _body(
    BuildContext context, {
    required bool compact,
    required bool low,
    bool tight = false,
  }) {
    final set = found.set;
    final offer = state.offer?.set == set.id ? state.offer : null;
    final side = compact ? Space.x4 : Space.card;
    final numbers = SetNumbers(state: state, found: found, height: compact ? 60 : 72);
    final region = _region();
    final draws = !low && _drawing(context, 0) != null;
    final repeats = !panel && state.repeatable(found) != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        compact ? 6 : Space.x3,
        side,
        compact ? Space.x3 : Space.x4,
      ),
      child: Column(
        mainAxisSize: low ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: Targets.min,
            child: _Head(state: state, found: found, rest: rest),
          ),
          if (!panel && !(repeats && tight)) _PlanAndLast(state: state, found: found),
          if (repeats) _Repeat(state: state, found: found),
          if (draws)
            Expanded(
              child: _Stage(
                drawing: (room) => _drawing(context, room)!,
                onTap: shownPlates(set) == null ? null : () => showPlates(context, set),
                tooMany: shownPlates(set)?.overSleeve ?? false,
              ),
            ),
          // Without a drawing the numbers have the room to themselves.
          if (draws || low) numbers else Expanded(child: Center(child: numbers)),
          SizedBox(height: compact ? Space.x1 : Space.x2),
          SetSteppers(state: state, found: found),
          if (region != null) ...[
            SizedBox(height: compact ? Space.x2 : Space.x4),
            // The offer stands over the ruler, which keeps its room: the weight is being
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
                      child: _OfferRow(state: state, offer: offer),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// The ruler: of the set just done until it has an answer (and until the rest is over, to
  /// change it), else of this one. A done set has its own. Warm-ups have none.
  Widget? _region() {
    final last = found.set.done == null ? findSet(view, rest?.set) : null;
    if (last != null && last.set.role is! RoleWarmup) {
      final answered = last.set.done?.rpe != null;
      if (!answered || (state.rated == last.set.id && phase != RestPhase.over)) {
        return SetRpe(state: state, found: last, shown: found);
      }
    }
    return found.set.role is RoleWarmup ? null : SetRpe(state: state, found: found, shown: found);
  }

  /// The equipment for [room] px of height, or null for a machine and for a weight whose
  /// plates are not known.
  Widget? _drawing(BuildContext context, double room) {
    final set = found.set;
    final weight = state.weightOf(set);
    switch (equipmentOf(found.entry, set)) {
      case Equipment.barbell || Equipment.plates:
        final plates = shownPlates(set);
        // The caption is 26 px of it. The sleeve close up where there is room for it, else the
        // whole bar from the front.
        return plates == null
            ? null
            : PlateBar(
                plates: plates,
                compact: room < 128,
                stage: room >= 128,
                height: room >= 128 ? (room - 26).clamp(102, 190) : null,
              );
      case Equipment.dumbbell:
        return weight == null
            ? null
            : DumbbellGlyph(
                weight: number(weight.value),
                unit: unitText(weight.unit),
                perHand: found.entry.perHand,
                stage: room >= 128,
                height: room >= 128 ? (room - 26).clamp(102, 160) : null,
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
}

/// The equipment in the middle of the room it has.
class _Stage extends StatelessWidget {
  const _Stage({required this.drawing, required this.onTap, required this.tooMany});

  final Widget Function(double room) drawing;

  /// For plates: which ones, and what changes since the last set.
  final VoidCallback? onTap;

  /// The plates may not fit on the bar; the sheet behind the tap says more.
  final bool tooMany;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxHeight < 50
        ? (tooMany ? _said(context) : const SizedBox.shrink())
        : Pressable(
            key: const Key('drawing'),
            onTap: onTap,
            haptic: Haptic.selection,
            overlay: false,
            pressedScale: 0.99,
            tooltip: onTap == null ? null : context.s.ss('platesTitle'),
            child: Stack(
              children: [
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Center(child: drawing(box.maxHeight)),
                    ),
                  ),
                ),
                if (tooMany)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(
                      Icons.warning_amber_rounded,
                      key: const Key('too-many-plates'),
                      size: 20,
                      color: context.tokens.warning,
                      semanticLabel: context.s.ss('platesTooManyShort'),
                    ),
                  ),
              ],
            ),
          ),
  );

  /// Without the bar the warning is said in words; the plates are behind the plan.
  Widget _said(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      key: const Key('too-many-plates'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.warning_amber_rounded, size: 18, color: context.tokens.warning),
        const SizedBox(width: Space.x1),
        Text(
          context.s.ss('platesTooManyShort'),
          style: context.type.label.copyWith(color: context.tokens.fgMuted),
        ),
      ],
    ),
  );
}

/// "Same as last set: 102.5 kg × 5": one tap fills the card, and logs nothing.
class _Repeat extends StatelessWidget {
  const _Repeat({required this.state, required this.found});

  final SessionState state;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final last = state.repeatable(found)!;
    final reps = state.repeatsReps(found.set) ? ' × ${last.reps}' : '';
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: FittinChip(
          key: const Key('same-as-last'),
          icon: Icons.replay_rounded,
          label: s.ss('sameAsLast', {'what': '${weightText(last.weight!)}$reps'}),
          onTap: () => state.repeatLast(found.set.id),
        ),
      ),
    );
  }
}

// ---- The top of the card ----

/// Which set it is, always at the same place; on the right the rest, or before the first
/// set how to swipe.
class _Head extends StatelessWidget {
  const _Head({required this.state, required this.found, required this.rest});

  final SessionState state;
  final Found found;
  final RestTimer? rest;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final role = roleText(s, found.entry, found.set);
    final rest = this.rest;
    final Widget? right;
    if (rest != null) {
      right = Pressable(
        key: const Key('rest'),
        onTap: () => showRestSheet(context, state),
        haptic: Haptic.selection,
        overlay: false,
        pressedScale: 0.97,
        // A screen reader hears the time and then what a tap does.
        tooltip: s.ss('restSettings'),
        child: SizedBox(
          height: Targets.min,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RestClock(rest: rest),
            ),
          ),
        ),
      );
    } else if (state.app.heldRest?.workout == state.widget.workoutId) {
      right = Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: FittinChip(
            key: const Key('rest-start'),
            icon: Icons.play_arrow_rounded,
            label: s.ss('restStart'),
            onTap: state.app.restartRest,
          ),
        ),
      );
    } else if (state.showHint && role == null) {
      right = Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            s.ss('gestureHint'),
            key: const Key('gesture-hint'),
            style: type.label.copyWith(color: t.fgMuted),
          ),
        ),
      );
    } else {
      right = null;
    }
    return LayoutBuilder(
      builder: (context, box) {
        // Beside a rest the role stands only where it fits; what to do is still said by the
        // numbers and the button.
        final roomy = rest == null || box.maxWidth >= 300;
        return Row(
          children: [
            // The pill keeps its words on one line however large the text is.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _Pill(entry: found.entry, set: found.set),
              ),
            ),
            if (role != null && roomy) ...[
              const SizedBox(width: Space.x2 + 2),
              Flexible(
                flex: rest == null ? 1 : 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: rest == null ? double.infinity : 60),
                  child: Text(
                    role,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: type.label.copyWith(color: t.fgDim),
                  ),
                ),
              ),
            ],
            if (right != null) ...[const SizedBox(width: Space.x2), Expanded(child: right)],
          ],
        );
      },
    );
  }
}

/// "SET 2 / 4", with a tick when it is done and an arrow when it is skipped.
class _Pill extends StatelessWidget {
  const _Pill({required this.entry, required this.set});

  final EntryView entry;
  final SetView set;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final (icon, color) = set.done != null
        ? (Icons.check_rounded, t.success)
        : isSkipped(set)
        ? (Icons.redo_rounded, t.setSkipped)
        : (null, t.accent);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(
            pillText(context.s, entry, set),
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
  }
}

/// "Plan 97.5 × 3 ⓘ" on the left (tap: why this weight), "Last 95 × 3 @7" on the right
/// (tap: last time). The plan is in the accent when the numbers below differ from it.
class _PlanAndLast extends StatelessWidget {
  const _PlanAndLast({required this.state, required this.found});

  final SessionState state;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final set = found.set;
    final last = lastDone(found.entry, set);
    if (set.planned == null && last == null) return const SizedBox.shrink();
    final differs = differsFromPlan(set, state.weightOf(set), state.repsOf(set));
    final hidden = state.hidesTarget(set);
    final quiet = type.label.copyWith(color: t.fgMuted, fontFeatures: type.numInline.fontFeatures);
    Widget side(Key key, String words, VoidCallback onTap, Alignment align, Widget child) =>
        Pressable(
          key: key,
          onTap: onTap,
          haptic: Haptic.selection,
          overlay: false,
          pressedScale: 0.98,
          semanticLabel: words,
          excludeChildSemantics: true,
          child: SizedBox(
            height: Targets.min,
            child: Align(
              alignment: align,
              widthFactor: 1,
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        );
    return SizedBox(
      height: Targets.min,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (set.planned == null)
            const SizedBox.shrink()
          else
            Flexible(
              child: side(
                const Key('prescribed'),
                '${s.ss('prescribed')} ${planShort(s, set, hideRpe: hidden)}. ${s.t('whyWeight')}',
                () => state.showWhyOf(set.id),
                Alignment.centerLeft,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${s.ss('prescribed')} ', style: quiet),
                    Text(
                      planShort(s, set, hideRpe: hidden),
                      style: quiet.copyWith(
                        color: differs ? t.accent : t.fgDim,
                        fontWeight: differs ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.info_outline_rounded, size: 15, color: t.fgMuted),
                  ],
                ),
              ),
            ),
          if (last != null) ...[
            const SizedBox(width: Space.x3),
            Flexible(
              child: Builder(
                builder: (context) {
                  final text = s.ss(found.entry.lastTimeOtherDay ? 'lastOtherShort' : 'lastShort', {
                    'what': shortDone(last, timed: isTimed(set)),
                  });
                  return side(
                    const Key('last-time'),
                    text,
                    () => state.showLastTimeOf(found.entry.id),
                    Alignment.centerRight,
                    Text(text, style: quiet),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- The numbers ----

/// "102.5 kg × 3" on one line; each number opens its pad.
class SetNumbers extends StatelessWidget {
  const SetNumbers({super.key, required this.state, required this.found, required this.height});

  final SessionState state;
  final Found found;
  final double height;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final set = found.set;
    final weight = state.weightOf(set);
    final body = equipmentOf(found.entry, set) == Equipment.bodyweight;
    final timed = isTimed(set);
    final reps = state.repsOf(set);
    final planned = set.planned?.reps;
    final weightWords = weight == null
        ? (body ? s.ss('bw') : '—')
        : '${body ? '+' : ''}${number(weight.value)}';
    // Without an aim the plan stands there, quieter: nothing is counted yet.
    final repsWords =
        reps?.toString() ?? (planned == null ? '—' : repsText(s, planned).replaceAll(' s', ''));
    final unit = weight == null ? (body ? null : unitText(state.app.unit)) : unitText(weight.unit);
    Widget part(int flex, Key key, String label, VoidCallback onTap, Widget child) => Flexible(
      flex: flex,
      child: Pressable(
        key: key,
        onTap: onTap,
        overlay: false,
        haptic: Haptic.selection,
        pressedScale: 0.97,
        semanticLabel: label,
        excludeChildSemantics: true,
        child: ConstrainedBox(
          constraints: BoxConstraints.tightFor(height: height).copyWith(minWidth: Targets.gym),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            // Held at the baseline, about three quarters down: a number that has to shrink still
            // stands on one line with the other.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: const Alignment(0, 0.5),
              child: child,
            ),
          ),
        ),
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.05,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          part(
            5,
            const Key('weight-row'),
            '${s.t('typeWeight')}: $weightWords ${unit ?? ''}',
            () => state.typeWeight(set.id),
            BigNum(
              weightWords,
              unit: unit,
              size: NumSize.hero,
              color: weight == null && !body ? t.fgFaint : null,
              roll: true,
              fit: false,
            ),
          ),
          part(
            2,
            const Key('reps-row'),
            '${s.t(timed ? 'typeTime' : 'typeReps')}: $repsWords',
            () => state.typeReps(set.id),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // As high as the weight, so that both stand on one line.
                Text('\u200B', style: type.numHero),
                Text('× ', style: type.numberAt(26, color: t.fgMuted)),
                RollingNumber(
                  repsWords,
                  style: type.numberAt(44, color: reps == null ? t.fgMuted : t.fg),
                ),
                if (timed) Text(' ${s.ss('secsUnit')}', style: type.numberAt(20, color: t.fgMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// − and + for the weight, to the next one the gym has, and for the reps.
class SetSteppers extends StatelessWidget {
  const SetSteppers({super.key, required this.state, required this.found});

  final SessionState state;
  final Found found;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final set = found.set;
    final weight = state.weightOf(set);
    final body = equipmentOf(found.entry, set) == Equipment.bodyweight;
    final timed = isTimed(set);
    final step = set.step;
    return Row(
      children: [
        Expanded(
          child: StepPill(
            key: const Key('weight-steps'),
            // "± 2.5 kg": without the sign a new lifter reads the step as the weight.
            label: step == null
                ? unitText(weight?.unit ?? state.app.unit)
                : s.ss('stepOf', {'step': weightText(step)}),
            short: step == null ? null : s.ss('stepOf', {'step': number(step.value)}),
            minusLabel: s.t('lessWeight'),
            plusLabel: s.t('moreWeight'),
            onMinus: weight == null ? null : () => state.stepWeight(set.id, const PickLighter()),
            onPlus: weight == null && !body
                ? null
                : () => state.stepWeight(set.id, const PickHeavier()),
          ),
        ),
        const SizedBox(width: Space.x2),
        Expanded(
          child: StepPill(
            key: const Key('reps-steps'),
            label: s.ss(timed ? 'stepSecs' : 'stepReps'),
            minusLabel: s.t(timed ? 'lessTime' : 'fewerReps'),
            plusLabel: s.t(timed ? 'moreTime' : 'moreReps'),
            onMinus: state.repsOf(set) == 0 ? null : () => state.stepReps(set.id, -1),
            onPlus: () => state.stepReps(set.id, 1),
          ),
        ),
      ],
    );
  }
}

/// The ruler with a line over it: which set it is about, and what the answer means.
class SetRpe extends StatelessWidget {
  const SetRpe({super.key, required this.state, required this.found, required this.shown});

  final SessionState state;

  /// The set that is rated.
  final Found found;

  /// The set the card shows; null when there is none.
  final Found? shown;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final (:entry, :set) = found;
    final rpe = state.rpeOf(set);
    final done = set.done;
    final planned = set.planned?.rpe;
    // Rated first: only now what was planned.
    final meaning = rpe == null
        ? s.ss(done == null ? 'rpeLater' : 'rpeAsk')
        : state.app.ratesFirst && planned != null
        ? s.ss('rpeBoth', {'you': number(rpe), 'plan': number(planned)})
        : rpeMeaning(s, rpe);
    final String which;
    if (shown?.set.id == set.id || done == null) {
      which = s.ss('menuSet');
    } else {
      final what = shortDone(
        DoneSet(weight: done.weight, reps: done.reps),
        timed: isTimed(set),
      );
      which = shown != null && shown!.entry.id != entry.id
          ? '${entry.exercise.name} $what'
          : '${s.ss('setShort', {'i': placeOf(entry, set).$1})} · $what';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              flex: 3,
              child: Text(
                which,
                key: const Key('rpe-of'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(
                  color: t.fgMuted,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ),
            const SizedBox(width: Space.x2),
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  meaning,
                  key: const Key('rpe-meaning'),
                  maxLines: 1,
                  style: type.label.copyWith(color: rpe == null ? t.fgDim : t.fg),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        RpeRuler(
          key: const Key('rpe-ruler'),
          value: rpe,
          onChanged: (value) => state.chooseRpe(set.id, value),
          onMore: () => state.pickRpe(set.id),
        ),
      ],
    );
  }
}

String _offerText(Strings s, Offer offer) => s.sn('offerShort', offer.ids.length);

/// "Also change the 3 sets left?" where the ruler is.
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
            _offerText(s, offer),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type.body.copyWith(height: 1.25),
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
/// empty or skipped, a workout without exercises. What to do then is in the dock.
class NoSetCard extends StatelessWidget {
  const NoSetCard({super.key, required this.state, required this.view});

  final SessionState state;
  final WorkoutView view;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final entry = state.shownEntry;
    final Widget content;
    Found? last;
    if (entry == null) {
      content = EmptyState(
        icon: Icons.fitness_center_rounded,
        title: s.ss('emptyWorkoutTitle'),
        body: s.ss('emptyWorkoutBody'),
      );
    } else if (entry.skipped && openCount(view) > 0) {
      content = EmptyState(
        icon: Icons.redo_rounded,
        title: s.ss('skippedExerciseTitle', {'name': entry.exercise.name}),
        body: s.ss('skippedExerciseBody'),
      );
    } else if (entry.sets.isEmpty) {
      content = EmptyState(
        icon: Icons.playlist_add_rounded,
        title: s.ss('emptyExerciseTitle', {'name': entry.exercise.name}),
        body: s.ss('emptyExerciseBody'),
      );
    } else {
      final left = notDoneCount(view);
      // The last set of the workout is asked about like the others.
      last = doneLast(view);
      if (last?.set.role is RoleWarmup) last = null;
      content = EmptyState(
        icon: left == 0 ? Icons.done_all_rounded : Icons.check_rounded,
        iconColor: left == 0 ? t.success : null,
        title: s.ss(left == 0 ? 'allDoneTitle' : 'nothingOpenTitle'),
        body: left == 0 ? s.sn('allDoneBody', workDone(view)) : s.sn('nothingOpenBody', left),
      );
    }
    return SetFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.card, Space.x4, Space.card, Space.x4),
        child: Column(
          children: [
            Expanded(
              child: Center(child: SingleChildScrollView(child: content)),
            ),
            if (last != null) SetRpe(state: state, found: last, shown: null),
          ],
        ),
      ),
    );
  }
}
