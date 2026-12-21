/// Central application configuration.
///
/// The app uses **Firebase** as its backend. Firebase is configured per project
/// by running `flutterfire configure`, which generates `lib/firebase_options.dart`.
/// When that file still holds placeholder (empty) values, the app automatically
/// runs on the in-memory mock data layer so it works end-to-end out of the box.
///
/// `main()` sets [firebaseInitialized] to true only after a successful
/// `Firebase.initializeApp`. Set `--dart-define=USE_MOCK_DATA=true` to force
/// mock mode even when Firebase is configured.
///
/// Canvas personal-access-token linking defaults to a **client-side demo sync**
/// (Spark-compatible; token never written to Firestore). Set
/// `--dart-define=CANVAS_VIA_FUNCTIONS=true` after upgrading to Blaze to use
/// the existing `connectCanvasToken` / `syncNow` Cloud Functions path instead.
library;

class AppConfig {
  const AppConfig._();

  /// Set by main() once Firebase has been initialized with real options.
  static bool firebaseInitialized = false;

  /// Set by main(): the demo was already open before this page load.
  static bool demoWasOpen = false;

  /// Force mock mode even when Firebase is configured:
  /// `--dart-define=USE_MOCK_DATA=true`.
  static const bool forceMock =
      bool.fromEnvironment('USE_MOCK_DATA', defaultValue: false);

  /// Whether to use the mock data layer. Mock is used when forced, or whenever
  /// Firebase isn't configured / failed to initialize.
  static bool get useMockData => forceMock || !firebaseInitialized;

  /// When true, Canvas PAT connect/sync goes through Cloud Functions
  /// (`connectCanvasToken`, `syncNow`). Requires Blaze. Default false =
  /// client-side demo path (token held in memory only).
  static const bool canvasViaFunctions =
      bool.fromEnvironment('CANVAS_VIA_FUNCTIONS', defaultValue: false);

  /// Canvas instance base URL (no trailing slash). Override with
  /// `--dart-define=CANVAS_BASE_URL=https://...` if needed.
  static const String canvasBaseUrl = String.fromEnvironment(
    'CANVAS_BASE_URL',
    defaultValue: 'https://canyons.instructure.com',
  );

  /// Client-side Canvas PAT sync (Spark / early demo). Inverse of
  /// [canvasViaFunctions].
  static bool get useClientSideCanvas => !canvasViaFunctions;

  // ---- The Utah View (Ryan's publication: theutahview.com) ----

  /// Read stories from the live Utah View API (Cloudflare Worker). Public,
  /// no sign-in, CORS `*`. `--dart-define=UTAH_VIEW_LIVE=false` uses the
  /// repository's own `news_items` instead.
  static const bool utahViewLive =
      bool.fromEnvironment('UTAH_VIEW_LIVE', defaultValue: true);

  static const String utahViewApi = String.fromEnvironment(
    'UTAH_VIEW_API',
    defaultValue: 'https://api.theutahview.com',
  );

  /// Article links point here. On a phone with The Utah View app installed,
  /// these open the app (universal / app links); otherwise the website.
  static const String utahViewSite = String.fromEnvironment(
    'UTAH_VIEW_SITE',
    defaultValue: 'https://theutahview.com',
  );

  // ---- Photo Drop (Ryan's app: Cloudflare Pages + D1 + R2) ----

  /// Origin that serves Photo Drop's web app and `/api`.
  static const String photoDropOrigin = String.fromEnvironment(
    'PHOTO_DROP_ORIGIN',
    defaultValue: 'https://photo-drop.pages.dev',
  );

  /// Id of the Photo Drop folder whose sub-folders are Canyons Connect's
  /// event drops. Share it "anyone with the link can upload" in Photo Drop.
  /// Empty = use the repository's own photo events (Firebase / mock).
  static const String photoDropRootAlbum =
      String.fromEnvironment('PHOTO_DROP_ROOT_ALBUM', defaultValue: '');

  static bool get usePhotoDrop => photoDropRootAlbum.isNotEmpty;
}
