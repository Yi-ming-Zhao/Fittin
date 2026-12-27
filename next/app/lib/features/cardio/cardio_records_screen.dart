/// All cardio records, newest first, under the month they were done in.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import 'cardio_api.dart';
import 'cardio_record_screen.dart';
import 'cardio_screen.dart';
import 'cardio_strings.dart';

class CardioRecordsScreen extends StatefulWidget {
  const CardioRecordsScreen({super.key});

  @override
  State<CardioRecordsScreen> createState() => _CardioRecordsScreenState();
}

class _CardioRecordsScreenState extends State<CardioRecordsScreen> {
  static const _page = 30;
  final _cards = <CardioCard>[];
  final _scroll = ScrollController();
  bool _loading = false, _more = false, _failed = false;
  int? _version;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_more && !_loading && !_failed && _scroll.position.extentAfter < 600) _load();
    });
  }

  /// Also after an undo from a message.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.app.bodyVersion;
    if (version == _version) return;
    _version = version;
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// [reset] reads as much as is shown again, so that the place in the list is kept.
  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final app = context.appRead;
    setState(() => _loading = true);
    final before = reset || _cards.isEmpty ? null : _cards.last.at;
    final limit = reset && _cards.length > _page ? _cards.length : _page;
    final page = await app.attempt(
      () => app.core.cardioRecords(before: before, limit: limit),
      retry: again(() => _load(reset: reset)),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = page == null;
      if (page == null) return;
      if (reset) _cards.clear();
      _cards.addAll(page);
      _more = page.length == limit;
    });
  }

  Future<void> _open(CardioCard card) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => CardioRecordScreen(id: card.id)));
    if (mounted) await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = CardioStrings(s);
    final months = <((int, int), List<CardioCard>)>[];
    for (final card in _cards) {
      final day = at(card.at);
      final month = (day.year, day.month);
      if (months.lastOrNull?.$1 != month) months.add((month, []));
      months.last.$2.add(card);
    }
    return PageScaffold(
      layout: PageLayout.detail,
      controller: _scroll,
      children: [
        ScreenHeader(eyebrow: w.cardio, title: w.recordsTitle, back: true, bottom: Space.x2),
        for (final (i, (month, cards)) in months.indexed) ...[
          SectionLabel(
            monthText(s, month.$1, month.$2),
            top: i == 0 ? Space.x4 : Space.section,
            // The last month may go on below.
            trailing: i == months.length - 1 && _more ? null : w.count(cards.length),
          ),
          WorkoutGroup(
            children: [
              for (final card in cards)
                CardioRow(card: card, withMonth: false, onTap: () => _open(card)),
            ],
          ),
        ],
        if (_cards.isEmpty)
          _failed
              ? FittinCard(
                  child: ErrorState(
                    title: w.errorTitle,
                    body: w.errorBody,
                    onRetry: () => _load(reset: true),
                  ),
                )
              : _loading
              ? const WorkoutGroup(
                  children: [WorkoutRowSkeleton(), WorkoutRowSkeleton(), WorkoutRowSkeleton()],
                )
              : FittinCard(
                  child: EmptyState(
                    icon: Icons.directions_run_rounded,
                    title: w.noneTitle,
                    body: w.noneBody,
                  ),
                ),
      ],
    );
  }
}
