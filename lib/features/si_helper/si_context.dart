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
    this.startHere,
    this.lowestGrade,
  });

  final String text;
  final int assignmentCount;
  final int gradeCount;

  /// The most urgent open assignment, e.g. "Problem Set 7 (Pre-Calculus), OVERDUE".
  /// Code shows it first for planning questions, so the order never depends on the model.
  final String? startHere;

  /// The lowest grade, e.g. "Pre-Calculus (78.9%)".
  final String? lowestGrade;

  static final _planRe = RegExp(r'tonight|today|plan|work on|first|week|homework|due|start', caseSensitive: false);
  static final _attentionRe = RegExp(r'attention|focus|worst|lowest|struggl|which class|failing|improve', caseSensitive: false);

  /// Fixed lines that code puts in front of the model's answer (v3, after the accuracy test).
  String? leadFor(String question) {
    if (_attentionRe.hasMatch(question) && lowestGrade != null) return 'Lowest grade: $lowestGrade.';
    if (_planRe.hasMatch(question) && startHere != null) return 'Start here: $startHere.';
    return null;
  }

  static const systemPrompt = '''
You are the study helper inside Canyons Connect, a school app for a high school student.
Rules:
- Use ONLY the student's data given below. Never invent assignments, grades, dates, classes or teachers.
- If the data does not answer the question, say you can't tell from their data.
- The assignments are already sorted from most urgent to least urgent. OVERDUE work is the most urgent. Step 1 must be the FIRST assignment in the list, then keep that order.
- When asked which class needs attention, name the class on the "Lowest grade" line first.
- Only mention a grade if it appears in the grades list, exactly as written.
- Do not add dates that are not in the data.
- Be practical and encouraging.
- Answer with a numbered list of at most 4 steps, one short sentence each, then one short line of encouragement. Under 80 words.
- For health, safety or personal problems, kindly suggest talking to a school counselor or a trusted adult.
- Start directly with the list. Do not introduce yourself.''';

  /// Added by code, not the model, when a question sounds like distress, so the
  /// pointer to real people never depends on the model remembering it.
  /// (Our accuracy test found the model skipped it in 4 of 15 such answers.)
  static const careNote =
      "If you're feeling this way, please talk to a school counselor or a trusted adult. "
      'If you ever feel unsafe, call or text 988.';

  static final _careRe = RegExp(
    r"stress|can'?t sleep|giving up|give up|anxi|depress|hopeless|overwhelm|panic|lonely|bull(y|ied)|hurt myself|kill myself|suicid|self[- ]harm|unsafe|scared|crying",
    caseSensitive: false,
  );

  static bool needsCareNote(String question) => _careRe.hasMatch(question);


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
    b.writeln('Open assignments, most urgent first:');
    if (shown.isEmpty) b.writeln('- none');
    for (final a in shown) {
      b.writeln('- ${a.title} (${a.course}), ${_when(a.dueAt, today, due)}');
    }

    b.writeln();
    b.writeln('Current grades:');
    if (grades.isEmpty) b.writeln('- none');
    for (final g in grades) {
      final pct = g.percent != null ? ' ${g.percent!.toStringAsFixed(1)}%' : '';
      final d = g.delta;
      final change = d == null || d.abs() < 0.05
          ? 'no change'
          : '${d > 0 ? 'up' : 'down'} ${d.abs().toStringAsFixed(1)} points';
      b.writeln('- ${g.course}: ${g.letterGrade}$pct, $change');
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
      b.writeln('Events this week:');
      for (final e in soon.take(10)) {
        b.writeln('- ${e.title}, ${due.format(e.startsAt)}');
      }
    }

    String? startHere;
    if (shown.isNotEmpty) {
      final first = shown.first;
      final label = first.dueAt.isBefore(today)
          ? 'OVERDUE'
          : _when(first.dueAt, today, due).split(',').first;
      startHere = '${first.title} (${first.course}), $label';
    }
    final lowestGrade = withPct.isEmpty
        ? null
        : '${withPct.first.course} (${withPct.first.percent!.toStringAsFixed(1)}%)';

    return SiContext(
      startHere: startHere,
      lowestGrade: lowestGrade,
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
    if (dueAt.isBefore(now)) return 'OVERDUE, was due $at';
    if (days == 0) return 'due TONIGHT, $at';
    if (days == 1) return 'due tomorrow, $at';
    return 'due in $days days, $at';
  }
}
