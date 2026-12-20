import 'package:canyons_connect/features/si_helper/si_context.dart';
import 'package:canyons_connect/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 13, 18);

  Assignment a(String id, String title, DateTime due, {bool done = false}) => Assignment(
        id: id,
        userId: 'u',
        source: AssignmentSource.canvas,
        title: title,
        course: 'AP Chemistry',
        dueAt: due,
        status: done ? AssignmentStatus.done : AssignmentStatus.todo,
      );

  test('includes open work, marks overdue, skips done and far-off work', () {
    final ctx = SiContext.build(
      assignments: [
        a('1', 'Lab report', now.subtract(const Duration(days: 1))),
        a('2', 'Problem set', now.add(const Duration(days: 1))),
        a('3', 'Finished', now.add(const Duration(days: 1)), done: true),
        a('4', 'Far away', now.add(const Duration(days: 30))),
      ],
      grades: [
        Grade(
          id: 'g',
          userId: 'u',
          course: 'AP Chemistry',
          term: 'Q2',
          letterGrade: 'B+',
          schoolYear: '2026-27',
          updatedAt: now,
          percent: 88,
          previousPercent: 85,
        ),
      ],
      classes: const [],
      now: now,
    );
    expect(ctx.assignmentCount, 2);
    expect(ctx.text, contains('OVERDUE'));
    expect(ctx.text, contains('due tomorrow'));
    expect(ctx.text, contains('Lab report'));
    expect(ctx.text, isNot(contains('Finished')));
    expect(ctx.text, isNot(contains('Far away')));
    expect(ctx.text, contains('AP Chemistry: B+ 88.0%, up 3.0 points'));
  });

  test('adds the counselor note only for distress questions', () {
    expect(SiContext.needsCareNote("I'm so stressed I can't sleep"), isTrue);
    expect(SiContext.needsCareNote('I feel like giving up'), isTrue);
    expect(SiContext.needsCareNote('What should I work on tonight?'), isFalse);
    expect(SiContext.needsCareNote('Make me a plan for this week.'), isFalse);
  });

  test('code-side lead: most urgent first for plans, lowest grade for attention', () {
    final ctx = SiContext.build(
      assignments: [
        a('1', 'Lab Report', now.add(const Duration(hours: 4))),
        a('2', 'Problem Set 7', now.subtract(const Duration(days: 1))),
      ],
      grades: const [],
      classes: const [],
      now: now,
    );
    expect(ctx.leadFor('What should I work on tonight?'), 'Start here: Problem Set 7 (AP Chemistry), OVERDUE.');
    expect(ctx.leadFor('Which class needs the most attention?'), isNull);
    expect(ctx.leadFor('What is my grade in Chemistry?'), isNull);
  });
}
