import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the Canvas token is kept between launches. Swappable for tests.
abstract class TokenVault {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// The operating system's secure store: Keychain on iPhone and Mac, Android
/// Keystore-backed encryption, and DPAPI-encrypted storage on Windows.
class SecureTokenVault implements TokenVault {
  const SecureTokenVault();

  static const _key = 'canvas_personal_access_token';

  static const _storage = FlutterSecureStorage(
    // Only readable on this device, after it has been unlocked once.
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
    // The legacy keychain needs no Keychain Sharing entitlement, so unsigned
    // local Mac builds can still save the token.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// Holds the student's Canvas personal access token.
///
/// Security:
///  * On iPhone, Mac, Windows and Android the token is saved in the OS secure
///    store ([SecureTokenVault]) so the student pastes it once.
///  * On the web it stays **in memory only** (browser storage is not a safe
///    place for a bearer token) and is lost when the tab closes.
///  * Never written to Firestore, SharedPreferences, logs, or integration docs.
///  * Never log [token] or include it in exception messages.
class CanvasTokenStore {
  CanvasTokenStore({TokenVault? vault, bool? persist})
      : _vault = vault ?? const SecureTokenVault(),
        persists = persist ?? !kIsWeb;

  static CanvasTokenStore instance = CanvasTokenStore();

  final TokenVault _vault;

  /// Whether the token survives an app restart on this platform.
  final bool persists;

  String? _token;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  /// Returns the token, or null if unset. Callers must not log the value.
  String? get token => _token;

  /// Loads a saved token at startup. Failures are swallowed (the student can
  /// reconnect) and never surface the token.
  Future<void> load() async {
    if (!persists) return;
    try {
      final saved = await _vault.read();
      if (saved != null && saved.trim().isNotEmpty) _token = saved.trim();
    } catch (_) {
      // Keychain unavailable / corrupted: behave as not connected.
    }
  }

  /// Keeps [token] for this session and, where supported, saves it securely.
  Future<void> save(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Canvas access token is required');
    }
    _token = trimmed;
    if (!persists) return;
    try {
      await _vault.write(trimmed);
    } catch (_) {
      // Still usable for this session even if the secure store refused it.
    }
  }

  Future<void> clear() async {
    _token = null;
    if (!persists) return;
    try {
      await _vault.delete();
    } catch (_) {}
  }
}
