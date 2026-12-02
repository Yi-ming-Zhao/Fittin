/// A calendar is planning metadata, never a source of performed sets or a
/// replacement for progression. Civil days use UTC midnight for DST-safe math.
class AnnualSlot {
  AnnualSlot(this.id, this.workout, this.name, DateTime day) : day = civil(day);
  final String id, workout, name;
  final DateTime day;
  AnnualSlot shift(int days) =>
      AnnualSlot(id, workout, name, day.add(Duration(days: days)));
  Map<String, dynamic> toJson() => {
    'id': id,
    'workout': workout,
    'name': name,
    'day': ymd(day),
  };
  factory AnnualSlot.fromJson(Map j) =>
      AnnualSlot(j['id'], j['workout'], j['name'], DateTime.parse(j['day']));
}

DateTime civil(DateTime t) => DateTime.utc(t.year, t.month, t.day);
String ymd(DateTime t) => t.toIso8601String().split('T').first;
const annualScheduleKey = 'personalAnnualCalendar';

class AnnualPhase {
  AnnualPhase(this.id, this.name, DateTime start, this.slots, {DateTime? until})
    : start = civil(start),
      until = until == null ? null : civil(until);
  final String id, name;
  final DateTime start;
  final DateTime? until;
  DateTime get lastDay => slots.fold<DateTime>(
    until ?? start,
    (v, s) => s.day.isAfter(v) ? s.day : v,
  );
  AnnualPhase shifted(int days) => AnnualPhase(
    id,
    name,
    start.add(Duration(days: days)),
    [for (final s in slots) s.shift(days)],
    until: until?.add(Duration(days: days)),
  );
  final List<AnnualSlot> slots;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'start': ymd(start),
    if (until != null) 'until': ymd(until!),
    'slots': slots.map((s) => s.toJson()).toList(),
  };
  factory AnnualPhase.fromJson(Map j) => AnnualPhase(
    j['id'],
    j['name'],
    DateTime.parse(j['start']),
    [for (final s in j['slots']) AnnualSlot.fromJson(s)],
    until: j['until'] == null ? null : DateTime.parse(j['until']),
  );
}

class AnnualSchedule {
  AnnualSchedule(Iterable<AnnualPhase> input)
    : phases = List.unmodifiable(input) {
    final ids = <String>{};
    for (final (i, p) in phases.indexed) {
      if (p.name.trim().isEmpty ||
          !ids.add(p.id) ||
          p.until != null && p.until!.isBefore(p.start) ||
          i + 1 < phases.length && !p.lastDay.isBefore(phases[i + 1].start) ||
          (i > 0 && !p.start.isAfter(phases[i - 1].start))) {
        throw const FormatException('phase-order');
      }
      for (final s in p.slots) {
        if (!ids.add(s.id) ||
            s.day.isBefore(p.start) ||
            (i + 1 < phases.length && !s.day.isBefore(phases[i + 1].start))) {
          throw const FormatException('session-overlap');
        }
      }
    }
  }
  final List<AnnualPhase> phases;
  factory AnnualSchedule.read(Map<String, dynamic> engine) {
    final data = engine[annualScheduleKey];
    if (data == null) return AnnualSchedule([]);
    if (data is! Map || data['v'] != 1 || data['phases'] is! List) {
      throw const FormatException('calendar-version');
    }
    return AnnualSchedule([
      for (final j in data['phases']) AnnualPhase.fromJson(j),
    ]);
  }
  Map<String, dynamic> get json => {
    'v': 1,
    'phases': [for (final p in phases) p.toJson()],
  };
  AnnualSchedule add(AnnualPhase p) => AnnualSchedule(
    [...phases, p]..sort((a, b) => a.start.compareTo(b.start)),
  );

  AnnualSchedule reschedule(String id, DateTime target, DateTime today) {
    final index = phases.indexWhere((p) => p.id == id);
    final floor = civil(today), day = civil(target);
    if (index < 0 ||
        phases[index].start.isBefore(floor) ||
        day.isBefore(floor)) {
      throw const FormatException('past-phase');
    }
    final delta = day.difference(phases[index].start).inDays;
    return AnnualSchedule([
      for (final (i, p) in phases.indexed) i < index ? p : p.shifted(delta),
    ]);
  }

  AnnualSchedule moveEnd(String id, DateTime target, DateTime today) {
    final i = phases.indexWhere((p) => p.id == id);
    final floor = civil(today), day = civil(target);
    if (i < 0 || phases[i].lastDay.isBefore(floor) || day.isBefore(floor)) {
      throw const FormatException('past-phase');
    }
    final p = phases[i], delta = day.difference(p.lastDay).inDays;
    final changed = [
      for (final s in p.slots) s.day.isBefore(floor) ? s : s.shift(delta),
    ];
    for (var j = 0; j < changed.length; j++) {
      if (!p.slots[j].day.isBefore(floor) && changed[j].day.isBefore(floor)) {
        throw const FormatException('past-session');
      }
    }
    return AnnualSchedule([
      ...phases.take(i),
      AnnualPhase(p.id, p.name, p.start, changed, until: day),
      ...phases.skip(i + 1).map((p) => p.shifted(delta)),
    ]);
  }

  AnnualSchedule insertRecovery(
    DateTime from,
    DateTime today, {
    required String id,
    required String name,
    int days = 7,
  }) {
    final day = civil(from), span = Duration(days: days);
    if (day.isBefore(civil(today)) || days < 1 || days > 90) {
      throw const FormatException('recovery');
    }
    final out = <AnnualPhase>[];
    for (final p in phases) {
      if (!p.start.isBefore(day)) {
        out.add(p.shifted(days));
        continue;
      }
      if (p.lastDay.isBefore(day)) {
        out.add(p);
        continue;
      }
      out.add(
        AnnualPhase(
          p.id,
          p.name,
          p.start,
          p.slots.where((s) => s.day.isBefore(day)).toList(),
          until: day.subtract(const Duration(days: 1)),
        ),
      );
      out.add(
        AnnualPhase('$id:resume', p.name, day.add(span), [
          for (final s in p.slots)
            if (!s.day.isBefore(day)) s.shift(days),
        ], until: p.until?.add(span)),
      );
    }
    out.add(
      AnnualPhase(id, name, day, [], until: day.add(Duration(days: days - 1))),
    );
    return AnnualSchedule(out..sort((a, b) => a.start.compareTo(b.start)));
  }
}
