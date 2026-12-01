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
  AnnualPhase(this.id, this.name, DateTime start, this.slots)
    : start = civil(start);
  final String id, name;
  final DateTime start;
  final List<AnnualSlot> slots;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'start': ymd(start),
    'slots': slots.map((s) => s.toJson()).toList(),
  };
  factory AnnualPhase.fromJson(Map j) => AnnualPhase(
    j['id'],
    j['name'],
    DateTime.parse(j['start']),
    [for (final s in j['slots']) AnnualSlot.fromJson(s)],
  );
}

class AnnualSchedule {
  AnnualSchedule(Iterable<AnnualPhase> input)
    : phases = List.unmodifiable(input) {
    final ids = <String>{};
    for (final (i, p) in phases.indexed) {
      if (p.name.trim().isEmpty ||
          !ids.add(p.id) ||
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
      for (final (i, p) in phases.indexed)
        i < index
            ? p
            : AnnualPhase(p.id, p.name, p.start.add(Duration(days: delta)), [
                for (final s in p.slots) s.shift(delta),
              ]),
    ]);
  }
}
