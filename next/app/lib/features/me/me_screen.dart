/// The tab Me (1.6 "My Fittin"): who trains, where they train, how the app looks, and
/// what it keeps. Every row says what is set now, so most questions are answered without
/// opening anything.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/version.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../design/gallery.dart';
import '../agent/agent_settings_screen.dart';
import '../cardio/activities_screen.dart';
import 'about_screen.dart';
import 'account_screen.dart';
import 'appearance_screen.dart';
import 'backups_screen.dart';
import 'converter_sheet.dart';
import 'data_screen.dart';
import 'exercises_screen.dart';
import 'guide_screen.dart';
import 'gym_drawing.dart';
import 'gyms_screen.dart';
import 'look_widgets.dart';
import 'me_sheets.dart';
import 'me_strings.dart';
import 'me_widgets.dart';
import 'milestones_screen.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key, this.developer = kDebugMode});

  /// Shows what only those who build the app need: the gallery of its parts. Never in a
  /// release.
  final bool developer;

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  DataView? _data;
  GymForm? _gym;
  GymSample? _sample;
  int? _exercises;
  Milestones? _milestones;

  /// The newest backup; null in a browser and before it was read.
  BackupCard? _backup;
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
    final core = app.core;
    final read = await readFor(app, () async {
      final gym = (await core.gyms()).first.form;
      return (
        gym,
        await core.gymSample(gym, wanted: usualSample(gym.collarEach.unit)),
        await core.data(),
        (await core.exercises('')).length,
        await core.milestones(),
        app.device.isWeb ? null : (await core.backups()).firstOrNull,
      );
    });
    if (read == null || !mounted) return;
    final (values, failure) = read;
    setState(() {
      _failure = failure;
      if (values == null) return;
      _gym = values.$1;
      _sample = values.$2;
      _data = values.$3;
      _exercises = values.$4;
      _milestones = values.$5;
      _backup = values.$6;
    });
  }

  /// Opens a page, and reads everything again when it is closed.
  Future<void> _open(Widget page) async {
    await openPage<void>(context, page);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final failure = _failure;
    final wide = MediaQuery.sizeOf(context).width >= 360;
    return PageScaffold(
      wide: true,
      children: [
        ScreenHeader(eyebrow: s.ms('hubEyebrow'), title: s.ms('hubTitle')),
        TwoColumns(
          left: [
            _YouCard(data: _data),
            SectionLabel(s.ms('training')),
            if (failure != null)
              PageFailure(title: s.ms('errMe'), failure: failure, onRetry: _load)
            else ...[
              _GymCard(form: _gym, sample: _sample, onTap: () => _open(const GymsScreen())),
              const SizedBox(height: Space.cardGap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _exerciseCard(s)),
                    SizedBox(width: wide ? Space.cardGap : Space.x2),
                    Expanded(child: _milestoneCard(s)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: Space.cardGap),
            RowGroup(
              children: [
                SettingsRow(
                  key: const Key('me-logging'),
                  icon: app.logsInList ? Icons.view_list_rounded : Icons.style_outlined,
                  label: s.ms('logging'),
                  value: s.ms(app.logsInList ? 'list' : 'cards'),
                  onTap: () => showLoggingSheet(context),
                ),
                SettingsRow(
                  key: const Key('me-rest'),
                  icon: Icons.notifications_none_rounded,
                  label: s.ms('restSignal'),
                  value: restSignalText(s, app.settings),
                  onTap: () => showRestSignalSheet(context),
                ),
                SettingsRow(
                  key: const Key('me-cardio'),
                  icon: Icons.directions_run_rounded,
                  label: s.ms('cardioActivities'),
                  onTap: () => _open(const ActivitiesScreen.library()),
                ),
                SettingsRow(
                  key: const Key('me-converter'),
                  icon: Icons.swap_horiz_rounded,
                  label: s.ms('converter'),
                  onTap: () => showConverter(context),
                ),
                SettingsRow(
                  key: const Key('me-guide'),
                  icon: Icons.menu_book_rounded,
                  label: s.ms('guide'),
                  onTap: () => _open(const GuideScreen()),
                ),
              ],
            ),
          ],
          right: [
            SizedBox(height: TwoColumns.above(context, Space.cardGap)),
            const RowGroup(children: [AgentStatusRow()]),
            SectionLabel(s.ms('look')),
            _LookCard(onOpen: () => _open(const AppearanceScreen())),
            SectionLabel(s.ms('yourData')),
            RowGroup(
              children: [
                SettingsRow(
                  key: const Key('me-backups'),
                  icon: Icons.history_rounded,
                  label: s.ms('backups'),
                  value: app.device.isWeb
                      ? s.ms('backupsWeb')
                      : _backup == null
                      ? null
                      : recentText(s, _backup!.at),
                  onTap: () => _open(const BackupsScreen()),
                ),
                SettingsRow(
                  key: const Key('me-data'),
                  icon: Icons.shield_outlined,
                  label: s.ms('dataPrivacy'),
                  onTap: () => _open(const DataScreen()),
                ),
                ListenableBuilder(
                  listenable: app.account,
                  builder: (context, _) => SettingsRow(
                    key: const Key('me-account'),
                    icon: app.account.server == null
                        ? Icons.cloud_off_rounded
                        : Icons.cloud_outlined,
                    label: s.ac('account'),
                    sub: accountRowText(s, app.account),
                    onTap: () => _open(const AccountScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.cardGap),
            RowGroup(
              children: [
                SettingsRow(
                  key: const Key('me-about'),
                  icon: Icons.info_outline_rounded,
                  label: s.ms('about'),
                  value: appVersion,
                  onTap: () => _open(const AboutScreen()),
                ),
                if (widget.developer)
                  SettingsRow(
                    icon: Icons.palette_outlined,
                    label: s.t('designGallery'),
                    onTap: () => openPage<void>(context, const GalleryScreen()),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _exerciseCard(Strings s) {
    final count = _exercises;
    if (count == null) return const SkeletonCard(lines: [0.6, 0.4, 0.8], height: 124);
    final own = _data?.exercises ?? 0;
    return StatCard(
      key: const Key('me-exercises'),
      label: s.ms('exercises'),
      value: '$count',
      caption: own == 0 ? s.ms('ownNone') : s.mn('own', own),
      onTap: () => _open(const ExercisesScreen()),
    );
  }

  Widget _milestoneCard(Strings s) {
    final chosen = _milestones;
    if (chosen == null) return const SkeletonCard(lines: [0.6, 0.4, 0.8], height: 124);
    return StatCard(
      key: const Key('me-milestones'),
      label: s.ms('milestonesCard'),
      value: '${chosen.exercises.length}',
      caption: s.zh
          ? chosen.exercises.map((lift) => lift.name).join('、')
          : chosen.exercises.map((lift) => lift.name).join(', '),
      onTap: () => _open(const MilestonesScreen()),
    );
  }
}

/// The lifter: the name (tap to change it), what they did so far, and the two settings
/// everything else is written in.
class _YouCard extends StatelessWidget {
  const _YouCard({required this.data});

  final DataView? data;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final t = context.tokens;
    final type = context.type;
    final name = app.settings?.displayName;
    final data = this.data;
    final first = data?.firstAt;
    final did = data == null
        ? ''
        : first == null
        ? s.ms('noWorkouts')
        : s.mn('since', data.workouts, {'date': _day(s, first)});
    return FittinCard(
      glow: true,
      highlight: true,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Pressable(
            key: const Key('me-name'),
            onTap: () => showNameSheet(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.card)),
            pressedScale: 1,
            semanticLabel: '${name ?? s.ms('addName')}, $did',
            excludeChildSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.card, Space.card, Space.x3, Space.x4),
              child: Row(
                children: [
                  _Monogram(name: name),
                  const SizedBox(width: Space.x4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name ?? s.ms('addName'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: name == null ? type.heading.copyWith(color: t.fgDim) : type.title,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          did,
                          style: type.label.copyWith(
                            color: t.fgDim,
                            fontFeatures: type.numInline.fontFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  Icon(Icons.edit_outlined, size: 20, color: t.fgMuted),
                  const SizedBox(width: Space.x2),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.card, 0, Space.card, Space.x2),
            child: Column(
              children: [
                const RowLine(),
                ControlRow(
                  label: s.ms('unit'),
                  control: FittinSegmented<bool>(
                    key: const Key('unit'),
                    value: app.unit is WeightUnitKg,
                    options: const [(true, 'kg'), (false, 'lb')],
                    onChanged: (kg) =>
                        app.setUnit(kg ? const WeightUnitKg() : const WeightUnitLbs()),
                    expand: false,
                  ),
                ),
                const RowLine(),
                ControlRow(
                  label: s.ms('language'),
                  control: FittinSegmented<String>(
                    key: const Key('language'),
                    value: app.language,
                    options: const [('en', 'English'), ('zh', '中文')],
                    onChanged: app.setLanguage,
                    expand: false,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The day, with its year when that is not this one.
  static String _day(Strings s, double ms) {
    final day = at(ms);
    if (day.year == DateTime.now().year) return shortDateText(s, day);
    return s.zh ? '${day.year}年${shortDateText(s, day)}' : '${shortDateText(s, day)} ${day.year}';
  }
}

/// The first letter of the name in the display font; a person when there is no name.
class _Monogram extends StatelessWidget {
  const _Monogram({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = this.name;
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: t.accentDim,
        border: Border.all(color: t.accent.withValues(alpha: 0.45), width: hairline(context)),
      ),
      child: name == null
          ? Icon(Icons.person_outline_rounded, size: 26, color: t.accent)
          : Text(
              name.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: context.type.title.copyWith(color: t.accent, height: 1),
            ),
    );
  }
}

/// The gym weights are rounded for, with its bar as it is loaded there.
class _GymCard extends StatelessWidget {
  const _GymCard({required this.form, required this.sample, required this.onTap});

  final GymForm? form;
  final GymSample? sample;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final form = this.form;
    if (form == null) return const SkeletonCard(lines: [0.2, 0.5, 0.9, 0.7], height: 212);
    return FittinCard(
      key: const Key('me-gym'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(s.ms('gym')),
                    const SizedBox(height: 6),
                    Text(
                      form.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.title,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: t.fgFaint),
            ],
          ),
          if (sample?.plates case final plates?) ...[
            const SizedBox(height: Space.x3),
            PlateBar(plates: plates, compact: true, caption: false),
          ],
          const SizedBox(height: Space.x3),
          Text(gymSummary(s, form), style: type.label.copyWith(color: t.fg)),
          const SizedBox(height: 2),
          Text(
            s.ms('gymLine'),
            style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

/// The palette in use and the others as one tap each; the card opens Appearance.
class _LookCard extends StatelessWidget {
  const _LookCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            key: const Key('me-look'),
            onTap: onOpen,
            pressedScale: 1,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.card)),
            semanticLabel: '${s.ms('appearance')}, ${paletteName(context)}',
            excludeChildSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.card, Space.card, Space.card, Space.x2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow(s.ms('palette')),
                        const SizedBox(height: 6),
                        Text(
                          paletteName(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.title,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 22, color: t.fgFaint),
                ],
              ),
            ),
          ),
          const PaletteDots(padding: EdgeInsets.symmetric(horizontal: Space.x3)),
          const SizedBox(height: Space.x3),
        ],
      ),
    );
  }
}
