/// A plan as a page to print, and a day of it for the calendar of the phone. The core writes
/// both; here they are handed over as files.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import 'plan_table_strings.dart';
import 'plan_words.dart';

/// Where the day [day] of the first week of [span] is.
DayPlace placeOf(ProgramView program, WeekSpan span, int day) {
  var before = 0;
  for (final (block, view) in program.blocks.indexed) {
    if (span.first <= before + view.weeks.length) {
      return DayPlace(round: 0, block: block, week: span.first - before - 1, day: day);
    }
    before += view.weeks.length;
  }
  throw StateError('week ${span.first} is not in the plan');
}

Future<void> givePage(BuildContext context, {required String id, required String name}) => _give(
  context,
  RequestProgramPage(id: id),
  name: '$name.html',
  mime: 'text/html',
);

/// Asks for the date first: a plan has days, not dates.
Future<void> giveDay(
  BuildContext context, {
  required String program,
  required DayPlace at,
  required String name,
}) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    helpText: PlanTableWords(context.appRead.s).whichDate,
    initialDate: now,
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: DateTime(now.year + 2, now.month, now.day),
  );
  if (date == null || !context.mounted) return;
  await _give(
    context,
    RequestDayEvent(
      id: program,
      at: at,
      date: Date(year: date.year, month: date.month, day: date.day),
    ),
    name: '$name.ics',
    mime: 'text/calendar',
  );
}

Future<void> _give(
  BuildContext context,
  Request request, {
  required String name,
  required String mime,
}) async {
  final app = context.appRead;
  final box = context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(Offset.zero) & const Size(1, 1);
  final text = await app.attempt(() async => (await app.core.ask(request) as ResponseText).value);
  if (text == null) return;
  try {
    await app.phone.files.give(
      // What no file can be called.
      name: name.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '-'),
      mime: mime,
      bytes: utf8.encode(text),
      origin: origin,
    );
  } on Object {
    app.say(PlanTableWords(app.s).notGiven);
  }
}
