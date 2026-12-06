import 'dart:typed_data';

import '../models/models.dart';

/// The single data contract the UI depends on. Two implementations exist:
///
///  * [MockRepository] — in-memory sample data, used when Firebase isn't
///    configured, so the app runs end-to-end for demos and UI work.
///  * `FirebaseRepository` — backed by Cloud Firestore + Storage + Functions,
///    selected automatically once `flutterfire configure` has been run.
///
/// `watch*` methods return live streams (Firestore snapshots in Firebase;
/// broadcast in mock) so the Now card, Due Soon, Grades, Inbox, Clubs, and
/// Photo Drop update without a manual refresh.
abstract class HubRepository {
  String get currentUserId;

  // ---- Profile ----
  Future<Profile?> getProfile();
  Stream<Profile?> watchProfile();
  Future<void> saveSettings(ProfileSettings settings);
  Future<void> saveProfileBasics({String? name, int? grade, bool? isIb});

  // ---- Schedule (Skyward-imported) ----
  Stream<List<ClassPeriod>> watchClassPeriods();
  Future<void> updateClassPeriod(ClassPeriod period);

  // ---- Assignments (Canvas + ManageBac merged) ----
  Stream<List<Assignment>> watchAssignments();
  Future<void> setAssignmentStatus(String id, AssignmentStatus status);

  // ---- Grades (Skyward) ----
  Stream<List<Grade>> watchGrades();

  // ---- Unified calendar ----
  Stream<List<CalendarEvent>> watchEvents();

  // ---- Inbox ----
  Stream<List<NotificationItem>> watchNotifications();
  Future<void> markNotificationRead(String id);
  Future<void> markAllNotificationsRead();

  // ---- The Utah View ----
  Future<List<Newsletter>> getNewsletters();
  Future<List<NewsItem>> getNews();

  // ---- Clubs ----
  Stream<List<Club>> watchClubs();
  Stream<List<ClubMembership>> watchMemberships();
  Future<void> setMembership(String clubId, MembershipStatus? status);

  /// Upload a club banner/cover image (e.g. Canva export). Server verifies the
  /// caller has joined the club, then sets `clubs/{id}.cover_url`.
  Future<void> setClubCover(String clubId, Uint8List bytes);

  // ---- Photo Drop ----
  Future<List<PhotoEvent>> getPhotoEvents();
  Future<List<Photo>> getPhotos(String eventId);
  Future<void> addPhoto(String eventId, Uint8List bytes, {String? caption});

  // ---- Setlist tracker (per-user) ----
  Stream<List<Setlist>> watchSetlists();

  /// Creates the setlist when [Setlist.id] is empty, otherwise overwrites it.
  /// Returns the saved setlist's id.
  Future<String> saveSetlist(Setlist setlist);
  Future<void> deleteSetlist(String id);

  // ---- Integrations / Connections ----
  Stream<List<Integration>> watchIntegrations();

  /// Begin linking a provider. For OAuth providers this returns an authorize
  /// URL the client opens; for credential providers [credentials] are sent to
  /// a Cloud Function and stored encrypted server-side (never in the client).
  /// For Canvas, pass [accessToken] for a personal access token. By default
  /// (Spark demo) the token stays in memory and sync runs on-device; with
  /// `CANVAS_VIA_FUNCTIONS=true` it is sent to `connectCanvasToken` instead.
  /// Never persisted to Firestore from the client.
  Future<ConnectResult> connect(
    IntegrationProvider provider, {
    Map<String, String>? credentials,
    String? accessToken,
  });
  Future<void> disconnect(IntegrationProvider provider);

  /// On-demand refresh (pull-to-refresh) for one provider or everything.
  Future<void> sync({IntegrationProvider? provider});
}

/// Outcome of a connect() call.
class ConnectResult {
  const ConnectResult.connected() : authorizeUrl = null, connected = true;
  const ConnectResult.needsOAuth(this.authorizeUrl) : connected = false;

  final String? authorizeUrl;
  final bool connected;
}
