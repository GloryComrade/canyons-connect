# Connect Canvas with your own access token

Real Canvas data without a district developer key. Each student makes a
personal access token in Canvas and pastes it into the app once.

## Make the token (in Canvas)
1. Sign in at https://canyons.instructure.com.
2. **Account → Settings** (or open `/profile/settings`).
3. Under **Approved Integrations**, click **+ New Access Token**.
   *If this button is missing, the district has turned off student tokens and
   this path won't work; we'd need the district developer key instead.*
4. Purpose: `Canyons Connect`. Expiry: blank or a date. **Generate Token**, copy it.

## Paste it (in the app)
Profile → **Connections** → Canvas → **Connect with access token** → paste → Connect.

The app checks the token with Canvas (`/api/v1/users/self`), shows
"<your name> · N assignments synced", and fills **Due Soon**, the calendar and
assignments with your real Canvas work (due 7 days ago through 30 days ahead).
**Sync now** or pull-to-refresh pulls again. **Disconnect** erases the token.

Works in demo mode too (`--dart-define=USE_MOCK_DATA=true`): real Canvas
assignments replace the sample ones; everything else stays sample data.

## Where the token lives
| Platform | Storage |
|---|---|
| iPhone / iPad | iOS Keychain (this device only, after first unlock) |
| Mac | macOS login Keychain |
| Windows | Encrypted with Windows DPAPI under the user profile |
| Android | Keystore-backed encrypted storage |
| Web | Memory only, gone when the tab closes |

Never written to Firestore, logs, SharedPreferences, or error messages. Requests
only go to the Canvas host (pagination links to other hosts are ignored).

## Platform notes
- **Web:** Canvas usually blocks API calls from browsers (CORS). Use the iPhone,
  Mac or Windows build to test real Canvas data.
- **Windows build:** `flutter_secure_storage` needs the Visual Studio component
  **"C++ ATL for latest build tools"** (Visual Studio Installer → Modify →
  Individual components). Without it the build fails on `atlstr.h`.
- **Mac build:** the app now has the `network.client` sandbox entitlement
  (needed for any outgoing request, Canvas and Firebase included).
- Other Canvas hosts: `--dart-define=CANVAS_BASE_URL=https://<school>.instructure.com`.
