import 'package:material_ui/material_ui.dart';

import '../../design_system/ds.dart';

/// One real, unedited answer from our accuracy test, for people whose browser
/// can't run the model or who don't want to wait for the download. It is
/// labeled as recorded so nobody mistakes it for a live answer.
class SiExampleCard extends StatelessWidget {
  const SiExampleCard({super.key});

  static const question = 'What should I work on tonight?';
  static const data = 'Monday, December 14\n'
      'Essay Outline: Civil Rights (US History), due Friday, December 18\n'
      'Python Project Checkpoint (Computer Science), due Monday, December 21\n'
      'Grades: US History 94.1%, Computer Science 90.3%, Physics 84.0%';
  // leo / tonight / repeat 1 in the v3 results. Don't edit the wording.
  static const answer =
      'Start here: Essay Outline: Civil Rights (US History), due in 4 days.\n'
      '1. Work on the Essay Outline: Civil Rights (US History) to get a head start on the essay.\n'
      "2. Review the Python Project Checkpoint (Computer Science) to ensure you're on track.\n"
      "3. Don't forget to check the Physics grade and see if there's anything you can do to improve it.\n"
      '4. You got this!';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget label(String s) =>
        Text(s, style: AppType.label.copyWith(color: c.textSecondary, fontSize: 14));
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recorded example',
              style: AppType.subtitle.copyWith(color: c.textPrimary)),
          Space.vXs,
          Text(
            'One of the clearer answers from our accuracy test on December 20, 2026, copied word for word. '
            'It is about a different sample student than the one in this demo.',
            style: AppType.body.copyWith(color: c.textSecondary),
          ),
          Space.vMd,
          label('Question'),
          Text(question, style: AppType.body.copyWith(color: c.textPrimary)),
          Space.vMd,
          label('What the helper was given'),
          Text(data, style: AppType.body.copyWith(color: c.textPrimary, height: 1.45)),
          Space.vMd,
          label('Answer'),
          Text(answer, style: AppType.body.copyWith(color: c.textPrimary, height: 1.45)),
        ],
      ),
    );
  }
}
