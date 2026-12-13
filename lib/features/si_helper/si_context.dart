import 'package:intl/intl.dart';

import '../../models/models.dart';

/// Builds the only information the study helper is allowed to use: the
/// student's open assignments, current grades and today's classes, as plain
/// text. The same text is shown to the student under "What the helper sees".
class SiContext {
  const SiContext({
    required this.text,
    required this.assignmentCount,
    required this.gradeCount,
  });

  final String text;
  final int assignmentCount;
  final int gradeCount;

  static const systemPrompt = '''
You are the study helper inside Canyons Connect, a school app for a high school student.
Rules:
- Use ONLY the student's data given below. Never invent assignments, grades, dates, classes or teachers.
- If the data does not answer the question, say you can't tell from their data.
- The assignments are already sorted from most urgent to least urgent. Keep that order when you make a plan.
- Only mention a grade if it appears in the grades list, exactly as written.
- Be practical and encouraging.
- Answer with a numbered list of at most 4 steps, one short sentence each, then one short line of encouragement. Under 80 words.
- For health, safety or personal problems, kindly suggest talking to a school counselor or a trusted adult.
- Start directly with the list. Do not introduce yourself.''';

  static SiContext build({
    required List<Assignment> assignments,
    required List<Grade> grades,
    required List<ClassPeriod> classes,
    List<CalendarEvent> events = const [],
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final day = DateFormat('EEEE, MMMM d');
    final due = DateFormat('EEE MMM d, h:mm a');
    final horizon = today.add(const Duration(days: 14));

    final open = assignments.where((a) => !a.isDone && a.dueAt.isBefore(horizon)).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final shown = open.take(15).toList();

    final b = StringBuffer()..writeln('Today is ${day.format(today)}.');

    b.writeln();
    b.writeln('Open assignments, most urgent first (when | class | title):');
    if (shown.isEmpty) b.writeln('- none');
    for (final a in shown) {
      b.writeln('- ${_when(a.dueAt, today, due)} | ${a.course} | ${a.title}');
    }

    b.writeln();
    b.writeln('Current grades (class | grade | change since last update):');
    if (grades.isEmpty) b.writeln('- none');
    for (final g in grades) {
      final pct = g.percent != null ? ' ${g.percent!.toStringAsFixed(1)}%' : '';
      final d = g.delta;
      final change = d == null || d.abs() < 0.05
          ? 'no change'
          : '${d > 0 ? 'up' : 'down'} ${d.abs().toStringAsFixed(1)} points';
      b.writeln('- ${g.course} | ${g.letterGrade}$pct | $change');
    }

    final withPct = grades.where((g) => g.percent != null).toList()
      ..sort((a, b) => a.percent!.compareTo(b.percent!));
    if (withPct.isNotEmpty) {
      final low = withPct.first;
      b.writeln('Lowest grade: ${low.course} (${low.percent!.toStringAsFixed(1)}%).');
    }

    final sorted = [...classes]..sort((a, b) => a.periodIndex.compareTo(b.periodIndex));
    final names = <String>{for (final c in sorted) c.className};
    if (names.isNotEmpty) {
      b.writeln();
      b.writeln('Classes: ${names.join(', ')}.');
    }

    final soon = events
        .where((e) =>
            e.type != 'assignment' &&
            e.startsAt.isAfter(today) &&
            e.startsAt.isBefore(today.add(const Duration(days: 7))))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    if (soon.isNotEmpty) {
      b.writeln();
      b.writeln('Events this week (date | event):');
      for (final e in soon.take(10)) {
        b.writeln('- ${due.format(e.startsAt)} | ${e.title}');
      }
    }

    return SiContext(
      text: b.toString().trim(),
      assignmentCount: shown.length,
      gradeCount: grades.length,
    );
  }

  /// Plain words a small model reads reliably: "OVERDUE", "due tonight", ...
  static String _when(DateTime dueAt, DateTime now, DateFormat fmt) {
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueAt.year, dueAt.month, dueAt.day);
    final days = dueDay.difference(today).inDays;
    final at = fmt.format(dueAt);
    if (dueAt.isBefore(now)) return 'OVERDUE (was due $at)';
    if (days == 0) return 'due TONIGHT ($at)';
    if (days == 1) return 'due tomorrow ($at)';
    return 'due in $days days ($at)';
  }
}
