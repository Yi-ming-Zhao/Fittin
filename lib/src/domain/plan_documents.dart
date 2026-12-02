import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'models/training_plan.dart';

class PlanDocuments {
  static String printable(PlanTemplate p, bool zh) {
    String esc(Object? v) => const HtmlEscape().convert(v?.toString() ?? '');
    final out = StringBuffer(
      '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="Content-Security-Policy" content="default-src \'none\';style-src \'unsafe-inline\'"><style>body{font:16px system-ui;max-width:54rem;margin:auto;padding:2rem}h2{border-bottom:1px solid}li{margin:.4rem 0}@media print{h2,h3{break-after:avoid}li{break-inside:avoid}}</style>',
    );
    out.write(
      '<title>${esc(p.name)}</title><h1>${esc(p.name)}</h1><p>${esc(p.description)}</p>',
    );
    for (final day in p.workouts) {
      out.write('<h2>${esc(day.dayLabel)} · ${esc(day.name)}</h2>');
      for (final e in day.exercises) {
        out.write(
          '<h3>${esc(e.name)}</h3><p>${zh ? "基础重量" : "Base load"}: ${esc(e.initialBaseWeight)} ${esc(e.loadUnit)} · ${zh ? "休息" : "Rest"}: ${e.restSeconds}s</p>',
        );
        for (final stage in e.stages) {
          out.write('<b>${esc(stage.name)}</b><ol>');
          for (final s in stage.sets) {
            out.write(
              '<li>${esc(s.kind)} · ${s.targetReps}${s.isAmrap ? "+" : ""} ${zh ? "次" : "reps"} · ×${s.intensity}${s.targetRpe == null ? "" : " · @${s.targetRpe}"}${s.dropTargets.map((d) => " → ${d.kg} kg × ${d.reps}").join()}</li>',
            );
          }
          out.write('</ol>');
        }
      }
    }
    return out.toString();
  }

  static String calendarDay(
    PlanTemplate plan,
    Workout day,
    DateTime localDay,
    DateTime generated,
  ) {
    String date(DateTime t) =>
        '${t.year.toString().padLeft(4, "0")}${t.month.toString().padLeft(2, "0")}${t.day.toString().padLeft(2, "0")}';
    String escape(String s) => s
        .replaceAll('\\', '\\\\')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\n', r'\n')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,');
    String fold(String s) {
      var used = 0;
      final b = StringBuffer();
      for (final c in s.runes) {
        final char = String.fromCharCode(c), size = utf8.encode(char).length;
        if (used + size > 75) {
          b.write('\r\n ');
          used = 1;
        }
        b.write(char);
        used += size;
      }
      return b.toString();
    }

    final stamp = generated
        .toUtc()
        .toIso8601String()
        .split('.')
        .first
        .replaceAll('-', '')
        .replaceAll(':', '');
    final id = sha256.convert(
      utf8.encode(jsonEncode([plan.id, day.id, date(localDay)])),
    );
    return [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Fittin//Personal plan//EN',
      'BEGIN:VEVENT',
      'UID:$id@fittin',
      'DTSTAMP:${stamp}Z',
      'DTSTART;VALUE=DATE:${date(localDay)}',
      'DTEND;VALUE=DATE:${date(DateTime(localDay.year, localDay.month, localDay.day + 1))}',
      'SUMMARY:${escape(day.name)}',
      'DESCRIPTION:${escape(day.exercises.map((e) => e.name).join("\n"))}',
      'END:VEVENT',
      'END:VCALENDAR',
      '',
    ].map(fold).join('\r\n');
  }
}
