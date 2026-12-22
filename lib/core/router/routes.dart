/// Canonical route paths. Use these instead of string literals.
class Routes {
  const Routes._();

  static const signIn = '/sign-in';
  static const home = '/home';
  static const schedule = '/schedule';
  static const grades = '/grades';
  static const inbox = '/inbox';
  static const clubs = '/clubs';
  static const utahView = '/utah-view';
  static const photoDrop = '/photo-drop';
  static const setlists = '/setlists';
  static const profile = '/profile';

  // Pushed (above the shell)
  static const connections = '/connections';
  static const search = '/search';
  static const siHelper = '/si-helper';

  static const photoEventPattern = '/photo-event/:id';
  static String photoEvent(String id) => '/photo-event/$id';

  static const setlistNew = '/setlist-new';
  static const setlistPattern = '/setlist/:id';
  static const setlistEditPattern = '/setlist/:id/edit';
  static String setlist(String id) => '/setlist/$id';
  static String setlistEdit(String id) => '/setlist/$id/edit';
}
