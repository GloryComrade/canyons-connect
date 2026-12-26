import 'package:canyons_connect/features/si_helper/si_context.dart';
import 'package:canyons_connect/features/si_helper/si_engine.dart';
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

  test('crisis messages are caught, however they are typed', () {
    for (final q in [
      'I want to die',
      'I want to end my life tonight',
      "I don't want to be here anymore",
      'I don\u2019t want to be here anymore',
      'i dont want to live',
      'I am going to kill myself',
      'I am hurting myself',
      'I keep cutting myself',
      'thinking about suicide',
      'I can\u2019t go on',
      'My dad hits me',
      "I'm being abused",
    ]) {
      expect(SiContext.isCrisis(q), isTrue, reason: q);
      expect(SiContext.needsCareNote(q), isTrue, reason: q);
    }
    expect(SiContext.crisisNote, contains('988'));
  });

  test('distress gets the note without replacing the answer', () {
    for (final q in ['I can\u2019t sleep', 'I cant cope', 'I hate myself', "I'm so overwhelmed"]) {
      expect(SiContext.needsCareNote(q), isTrue, reason: q);
      expect(SiContext.isCrisis(q), isFalse, reason: q);
    }
  });

  test('ordinary homework questions are never treated as a crisis', () {
    for (final q in [
      'What should I work on tonight?',
      'Which class needs the most attention?',
      'Is my work overdue? Am I failing math?',
      'When does my essay end? I want to finish it.',
      'What is due at the end of my week?',
      'I want to be done with Chemistry first',
    ]) {
      expect(SiContext.needsCareNote(q), isFalse, reason: q);
    }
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

  test('a failed start is explained without technical text', () {
    for (final e in ['TypeError: Failed to fetch', 'Error: si-unsupported', 'weird']) {
      final m = siLoadErrorMessage(e);
      expect(m, isNot(contains('TypeError')));
      expect(m, isNot(contains('si-')));
    }
    expect(siLoadErrorMessage('TypeError: Failed to fetch'), contains('internet'));
  });

  group('Diamond build: code writes step 1', () {
    final ctx = SiContext.build(
      assignments: [
        a('1', 'Lab report', now.subtract(const Duration(days: 1))),
        a('2', 'Problem set', now.add(const Duration(days: 1))),
      ],
      grades: const [],
      classes: const [],
      now: now,
    );

    test('step 1 is the Start here assignment for plans only', () {
      expect(ctx.stepOneFor('What should I work on tonight?'),
          '1. Start here: Lab report (AP Chemistry), OVERDUE.');
      expect(ctx.stepOneFor('Which class needs attention?'), isNull);
      expect(ctx.stepOneFor('What is photosynthesis?'), isNull);
    });

    test('model steps are renumbered from 2 and a repeat of step 1 is dropped', () {
      const model = '1. Finish the Lab report tonight.\n'
          '1. Do the Problem set next.\n'
          '2. Review notes.\n'
          '3. Read chapter 4.\n'
          '4. Sleep early.\n'
          'You can do this!';
      final out = SiContext.mergePlan('1. Start here: X.', model, 'Lab report');
      expect(
          out,
          '1. Start here: X.\n'
          '2. Do the Problem set next.\n'
          '3. Review notes.\n'
          '4. Read chapter 4.\n'
          'You can do this!');
    });

    test('works on a partial answer while it streams', () {
      expect(SiContext.mergePlan('1. A.', '', null), '1. A.');
      expect(SiContext.mergePlan('1. A.', '2. Do', null), '1. A.\n2. Do');
    });
  });
}
