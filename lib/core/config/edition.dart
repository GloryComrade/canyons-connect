/// Which competition build this is.
///
/// The default build is the one live at canyons-connect-dbd53c.web.app, which
/// the Presidential SI Challenge judges see: it says "SI", uses the original
/// sample school, and keeps the study helper exactly as its accuracy test
/// measured it.
///
/// `--dart-define=DIAMOND_EDITION=true` builds the Diamond Challenge version:
///  * says "AI" instead of "SI",
///  * names no real school or district (Diamond Challenge rules ask teams to
///    leave school names out),
///  * code writes step 1 of a study plan, so it always matches "Start here".
library;

class Edition {
  const Edition._();

  static const bool diamond =
      bool.fromEnvironment('DIAMOND_EDITION', defaultValue: false);

  /// "AI" in the Diamond build, "SI" in the SI Challenge build.
  static const String ai = diamond ? 'AI' : 'SI';

  // ---- Sample school (demo data and hints only) ----

  /// Tagline on the sign-in screen: "One app for everything at ___".
  static const String schoolPhrase = diamond ? 'your school' : 'Hillcrest';

  static const String emailDomain =
      diamond ? 'student.example.org' : 'student.canyonsdistrict.org';

  static const String mainOffice =
      diamond ? 'Main Office' : 'Hillcrest Main Office';
  static const String healthServices =
      diamond ? 'District Health Services' : 'Canyons Health Services';
  static const String newsletter =
      diamond ? 'The Weekly Bulletin' : 'The Husky Weekly';
  static const String newsletterUrl = diamond
      ? 'https://example.org/newsletter'
      : 'https://hillcrest.canyonsdistrict.org/newsletter';
  static const String roboticsLabTitle = diamond
      ? 'Inside the new robotics lab'
      : "Inside Canyons' new robotics lab";
  static const String roboticsLabBody = diamond
      ? 'A look inside the newly opened robotics and engineering lab.'
      : 'A look inside the newly opened robotics and engineering lab at Hillcrest.';
  static const String sportsDesk =
      diamond ? 'Sports Desk' : 'Husky Sports Desk';
  static const String sportsStoryBody = diamond
      ? 'A late-game stop sealed the win for the home team…'
      : 'A late-game stop sealed the win for the Huskies…';
  static const String ibStoryTitle = diamond
      ? 'What students actually think of the IB Diploma'
      : 'What Canyons students actually think of the IB Diploma';
  static const String roboticsClub = diamond
      ? 'Design, build, and compete with the school robotics team.'
      : 'Design, build, and compete with the Hillcrest robotics team.';
  static const String auditorium =
      diamond ? 'School Auditorium' : 'Hillcrest Auditorium';
}
