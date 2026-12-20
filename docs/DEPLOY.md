# Deploying Canyons Connect to Firebase

Project: **`canyons-connect-dbd53c`** (set as the default in `.firebaserc`, so
`firebase deploy` needs no `--project` flag).

Everything in the repo is ready. What's left is four console steps only the
project owner can do, then one script.

---

## 1. Console clicks (about 10 minutes)

1. **Turn on sign-in.**
   [Authentication → Sign-in method](https://console.firebase.google.com/project/canyons-connect-dbd53c/authentication/providers)
   → *Get started* if asked → **Google** → *Enable* → pick your email as the
   support email → *Save*. Then **Email/Password** → *Enable* → *Save*.
2. **Upgrade to Blaze** (pay as you go, still has the free tier).
   [Usage and billing → Details & settings](https://console.firebase.google.com/project/canyons-connect-dbd53c/usage/details)
   → *Modify plan* → **Blaze** → link or create a billing account.
   Strongly recommended right after: set a budget alert (e.g. $5) at
   [Billing → Budgets & alerts](https://console.cloud.google.com/billing/budgets).
3. **Turn on Storage** (Photo Drop uploads need it).
   [Storage](https://console.firebase.google.com/project/canyons-connect-dbd53c/storage)
   → *Get started* → **Start in production mode** (our `storage.rules` replace
   the defaults on deploy) → location **us-central1** (keeps it in the no-cost
   tier) → *Done*.
4. Nothing else in the console. Firestore is already created and its rules are
   already live.

## 2. Deploy (one command)

Prereqs on the machine: Node 22+, `npm install -g firebase-tools`, Flutter.
Run `firebase login` once per machine.

**Windows (PowerShell):**
```powershell
cd "F:\Projects\Canyons Connect"
git pull
firebase login
powershell -ExecutionPolicy Bypass -File .\scripts\deploy.ps1 all
```

**Mac:**
```bash
cd <repo>
git pull
firebase login
scripts/deploy.sh all        # flaky proxy? prefix: env -u HTTP_PROXY -u HTTPS_PROXY -u ALL_PROXY
```

`all` runs these in order (each also works on its own):

| Step | What it does | Needs |
|------|--------------|-------|
| `env` | Creates `firebase/functions/.env` with fresh random secrets. Skips if it already exists. | — |
| `rules` | Firestore rules + indexes (incl. the index the 15-min sync job needs). | Spark OK |
| `storage` | Storage rules for `photo-drops/` and `club-assets/`. | Blaze + step 1.3 |
| `functions` | Builds and deploys all Cloud Functions (Node 22). | Blaze + `.env` |
| `web` | Builds the live app (/) plus a no-sign-in sample-data demo (/demo/) and deploys Hosting → https://canyons-connect-dbd53c.web.app | Spark OK |
| `seed` | One-time school content (clubs, news, calendar, photo events). Safe to re-run; it won't duplicate. | functions |

The first functions deploy can take 3–5 minutes and may ask to enable a few
Google APIs (Cloud Build, Artifact Registry, Cloud Scheduler). Answer **yes**.

## 3. After deploying

- **Copy `firebase/functions/.env` to your other computer** (password manager
  or USB). Do **not** run `env` again there: `CREDENTIALS_ENC_KEY` must match
  on both machines once anyone connects an account.
- Check it worked: open https://canyons-connect-dbd53c.web.app, sign in with
  Google, and you should land on the Today screen with seeded clubs/news.
- Live native apps: `flutter run -d windows`, `flutter run -d macos`, or on the
  iPhone. Leave off `--dart-define=USE_MOCK_DATA=true` to use the real backend.
- Android only (later): Google sign-in on Android needs your debug SHA-1 added
  under [Project settings → Your apps](https://console.firebase.google.com/project/canyons-connect-dbd53c/settings/general).

## What changed in the repo to get here (Dec 2026)

- `.firebaserc` default project; `firebase.json` builds functions automatically
  before deploy (`predeploy`) and adds Hosting for the web build.
- Functions runtime **Node 20 → 22**. Google shut Node 20 down on 2026-10-30,
  so a Node 20 deploy would have been rejected.
- Firestore index override so the scheduled sync's collection-group query on
  `integrations.status` doesn't fail.
- Scheduled sync every **15 min** instead of every minute (cost).
- New `onPhotoCreated` / `onPhotoDeleted` functions keep each event's
  `photo_count` correct and delete the image file when a photo is deleted.
- `seed` won't duplicate content if run twice (`&force=1` to override).
- macOS app can now make network calls (`network.client` entitlement — without
  it the sandboxed Mac app can't reach Firebase).
- iOS `Info.plist` registers the URL schemes Google sign-in and the
  `canyonsconnect://` OAuth return need.
