/// The day and the time something was, in a row that opens the two pickers.
library;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

/// Asks for a day and then a time, not later than now. Null when either was closed.
Future<DateTime?> pickMoment(BuildContext context, DateTime from) async {
  final now = DateTime.now();
  final day = await showDatePicker(
    context: context,
    initialDate: from,
    firstDate: DateTime(2000),
    lastDate: now,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(from));
  if (time == null) return null;
  final picked = DateTime(day.year, day.month, day.day, time.hour, time.minute);
  return picked.isAfter(now) ? now : picked;
}
