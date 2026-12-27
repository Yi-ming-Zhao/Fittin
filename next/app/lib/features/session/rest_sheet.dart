/// The rest, from a tap on its time: how long it is, how long it is meant to be for this
/// exercise (today, or always), what happens then, and to pause, end or start it again.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/seconds.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'rest.dart';
import 'session_screen.dart';

const _presets = [60, 90, 120, 180, 240, 300];
const _step = 15;
const _longest = 3600;

/// The changes are made when the sheet closes, as one command.
Future<void> showRestSheet(BuildContext context, SessionState state) async {
  final app = context.appRead;
  final rest = app.rest;
  final entry = state.view == null ? null : findEntry(state.view!, rest?.entry);
  if (rest == null || entry == null) return;
  final choice = _Choice(entry);
  await showFittinSheet<void>(
    context,
    title: app.s.ss('restLabel'),
    eyebrow: entry.exercise.name,
    builder: (_) => _RestSheet(choice: choice, rest: rest),
  );
  if (choice.changed) await state.setRest(entry.id, seconds: choice.seconds, always: choice.always);
}

class _Choice {
  _Choice(this.entry) : seconds = entry.restSeconds, always = entry.ownRest != null;

  final EntryView entry;
  int? seconds;
  bool always;

  bool get changed =>
      seconds != entry.restSeconds ||
      always != (entry.ownRest != null) ||
      always && seconds != entry.ownRest;
}

class _RestSheet extends StatefulWidget {
  const _RestSheet({required this.choice, required this.rest});

  final _Choice choice;
  final RestTimer rest;

  @override
  State<_RestSheet> createState() => _RestSheetState();
}

class _RestSheetState extends State<_RestSheet> {
  void _set(int? seconds) => setState(() => widget.choice.seconds = seconds);

  /// 15 seconds more or less, on whole quarters of a minute; less than one is no plan.
  void _by(int by) {
    final now = widget.choice.seconds ?? 0;
    final next = by > 0 ? (now ~/ _step + 1) * _step : ((now + _step - 1) ~/ _step - 1) * _step;
    _set(next <= 0 ? null : next.clamp(_step, _longest));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    final choice = widget.choice;
    final seconds = choice.seconds;
    final set = widget.rest.set;
    final sound = app.settings?.restSound ?? true;
    final vibration = app.settings?.restVibration ?? true;
    final warm = choice.entry.sets.any((one) => one.id == set && one.role is RoleWarmup);
    // As it will be with the new plan, while the sheet is open.
    final running = app.rest ?? widget.rest;
    final shown = RestTimer(
      workout: running.workout,
      entry: running.entry,
      set: running.set,
      since: running.since,
      planned: seconds == choice.entry.restSeconds ? running.planned : seconds,
      pausedAt: running.pausedAt,
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: _Now(rest: shown)),
          const SizedBox(height: Space.x4),
          Row(
            spacing: Space.x2,
            children: [
              for (final (key, label, run) in [
                (
                  'rest-pause',
                  shown.paused ? 'restResume' : 'restPause',
                  () => app.pauseRest(!shown.paused),
                ),
                ('rest-again', 'restAgain', app.restartRest),
                (
                  'rest-end',
                  'restEnd',
                  () {
                    Navigator.of(context).pop();
                    app.endRest();
                  },
                ),
              ])
                Expanded(
                  child: SlotButton(key: Key(key), label: s.ss(label), onPressed: run),
                ),
            ],
          ),
          const SizedBox(height: Space.x5),
          Eyebrow(s.ss('restPlan')),
          const SizedBox(height: Space.x2),
          Row(
            children: [
              StepButton(
                key: const Key('rest-less'),
                icon: Icons.remove_rounded,
                label: s.ss('restLess'),
                onStep: seconds == null ? null : () => _by(-1),
              ),
              Expanded(
                child: Center(
                  child: BigNum(
                    seconds == null ? '—' : clock(seconds),
                    key: const Key('rest-planned'),
                    roll: true,
                    color: seconds == null ? t.fgMuted : null,
                    align: Alignment.center,
                  ),
                ),
              ),
              StepButton(
                key: const Key('rest-more'),
                icon: Icons.add_rounded,
                label: s.ss('restMore'),
                onStep: seconds == _longest ? null : () => _by(1),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          Row(
            children: [
              for (final (i, preset) in _presets.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _Preset(
                    key: Key('rest-$preset'),
                    label: clock(preset),
                    selected: seconds == preset,
                    onTap: () => _set(preset),
                  ),
                ),
              ],
            ],
          ),
          if (warm) ...[
            const SizedBox(height: Space.x2),
            Text(
              s.ss('restWarm'),
              textAlign: TextAlign.center,
              style: type.label.copyWith(color: t.fgMuted),
            ),
          ],
          const SizedBox(height: Space.x5),
          RowGroup(
            children: [
              SwitchRow(
                key: const Key('rest-always'),
                icon: Icons.push_pin_outlined,
                label: s.ss('restAlways'),
                sub: s.ss('restAlwaysSub', {'name': choice.entry.exercise.name}),
                value: choice.always,
                onChanged: (value) => setState(() => choice.always = value),
              ),
              // Kept in the core with the other settings: Me has the same two.
              SwitchRow(
                key: const Key('rest-sound'),
                icon: Icons.volume_up_outlined,
                label: s.ss('restSound'),
                value: sound,
                onChanged: (value) {
                  if (value) app.device.unlockSound();
                  app.change(() => app.core.setRestSignal(sound: value, vibration: vibration));
                },
              ),
              SwitchRow(
                key: const Key('rest-vibrates'),
                icon: Icons.vibration_rounded,
                label: s.ss('restVibrates'),
                value: vibration,
                onChanged: (value) =>
                    app.change(() => app.core.setRestSignal(sound: sound, vibration: value)),
              ),
              if (app.device.canShowRest)
                SwitchRow(
                  key: const Key('rest-outside'),
                  icon: Icons.lock_clock_outlined,
                  label: s.ss('restOutside'),
                  sub: s.ss('restOutsideSub'),
                  value: app.restOnLockScreen,
                  onChanged: app.setRestOnLockScreen,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The time in the hero size, with "of 3:00" or "+0:25" under it.
class _Now extends StatelessWidget {
  const _Now({required this.rest});

  final RestTimer rest;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final app = context.appRead;
    return EverySecond(
      builder: (context) {
        final now = app.nowMs();
        final phase = restPhase(rest, now);
        final color = restInk(t, rest, now);
        return Column(
          children: [
            BigNum(clock(rest.secondsAt(now)), size: NumSize.hero, color: color, roll: true),
            const SizedBox(height: Space.x1),
            Text(
              switch (phase) {
                _ when rest.paused => restNote(s, rest, now)!,
                RestPhase.open => s.ss('restOpen'),
                RestPhase.within => restNote(s, rest, now)!,
                RestPhase.over => '${restNote(s, rest, now)!} · ${s.ss('restOverWords')}',
              },
              style: type.label.copyWith(
                color: phase == RestPhase.over ? color : t.fgMuted,
                fontFeatures: type.numInline.fontFeatures,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A preset, 48 px high so that six fit beside each other on every phone.
class _Preset extends StatelessWidget {
  const _Preset({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.95,
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        height: Targets.min,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? t.accentDim : t.accentDim.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: selected ? t.accent.withValues(alpha: 0.5) : t.border,
            width: hairline(context),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: context.type.numberAt(
              15,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? t.accent : t.fgDim,
            ),
          ),
        ),
      ),
    );
  }
}
