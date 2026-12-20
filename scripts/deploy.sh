#!/usr/bin/env bash
# Canyons Connect — deploy to Firebase (macOS / Linux / Git Bash on Windows).
# Windows PowerShell users: scripts/deploy.ps1 does the same thing.
#
# Usage:
#   scripts/deploy.sh env        # create firebase/functions/.env with fresh secrets (once)
#   scripts/deploy.sh rules      # Firestore rules + indexes   (free Spark plan OK)
#   scripts/deploy.sh storage    # Storage rules               (needs Blaze + Storage enabled)
#   scripts/deploy.sh functions  # Cloud Functions             (needs Blaze + .env)
#   scripts/deploy.sh web        # build Flutter web + Firebase Hosting (Spark OK)
#   scripts/deploy.sh seed       # one-time school content (clubs, news, photo events)
#   scripts/deploy.sh all        # env (if missing) → rules → storage → functions → web → seed
#
# The project id comes from .firebaserc (canyons-connect-dbd53c). Override
# with PROJECT=<id>. If your local proxy resets connections, run with
#   env -u HTTP_PROXY -u HTTPS_PROXY -u ALL_PROXY scripts/deploy.sh …
set -euo pipefail
cd "$(dirname "$0")/.."

PROJECT="${PROJECT:-canyons-connect-dbd53c}"
REGION="us-central1"
BASE="https://${REGION}-${PROJECT}.cloudfunctions.net"
ENV_FILE="firebase/functions/.env"

need() { command -v "$1" >/dev/null || { echo "✗ Missing '$1'. $2"; exit 1; }; }

check_login() {
  need firebase "Install it with:  npm install -g firebase-tools"
  firebase projects:list >/dev/null 2>&1 || { echo "✗ Not signed in. Run:  firebase login"; exit 1; }
}

rand_hex() { openssl rand -hex 32; }
rand_b64() { openssl rand -base64 32; }

cmd_env() {
  if [ -f "$ENV_FILE" ]; then
    echo "✓ $ENV_FILE already exists — leaving it alone (CREDENTIALS_ENC_KEY must not change)."
    return
  fi
  need openssl "It ships with macOS and Git for Windows."
  cp firebase/functions/env.example "$ENV_FILE"
  local tmp; tmp="$(mktemp)"
  sed -e "s#^CREDENTIALS_ENC_KEY=.*#CREDENTIALS_ENC_KEY=$(rand_b64)#" \
      -e "s#^STATE_SIGNING_SECRET=.*#STATE_SIGNING_SECRET=$(rand_hex)#" \
      -e "s#^SEED_SECRET=.*#SEED_SECRET=$(rand_hex)#" \
      -e "s#^CANVAS_WEBHOOK_SECRET=.*#CANVAS_WEBHOOK_SECRET=$(rand_hex)#" \
      -e "s#^FUNCTIONS_BASE_URL=.*#FUNCTIONS_BASE_URL=${BASE}#" \
      "$ENV_FILE" > "$tmp" && mv "$tmp" "$ENV_FILE"
  echo "✓ Created $ENV_FILE with fresh secrets."
  echo "  Back it up (password manager) and copy it to your other computer — don't regenerate it there."
}

cmd_rules() {
  check_login
  firebase deploy --only firestore:rules,firestore:indexes --project "$PROJECT"
}

cmd_storage() {
  check_login
  firebase deploy --only storage --project "$PROJECT" || {
    echo "✗ Storage deploy failed. Turn on Storage first (needs Blaze):"
    echo "  https://console.firebase.google.com/project/${PROJECT}/storage"
    exit 1
  }
}

cmd_functions() {
  check_login
  [ -f "$ENV_FILE" ] || { echo "✗ $ENV_FILE missing. Run:  scripts/deploy.sh env"; exit 1; }
  # predeploy in firebase.json runs npm install + build for us.
  firebase deploy --only functions --project "$PROJECT" || {
    echo "✗ Functions deploy failed. If it mentions billing or the Blaze plan, upgrade here:"
    echo "  https://console.firebase.google.com/project/${PROJECT}/usage/details"
    exit 1
  }
}

cmd_web() {
  check_login
  need flutter "Install the Flutter SDK."
  # Sample-data demo (no sign-in needed, e.g. for judges) at /demo/.
  flutter build web --release --base-href /demo/ --dart-define=USE_MOCK_DATA=true
  rm -rf build/web-demo && mv build/web build/web-demo
  # Live app at /.
  flutter build web --release
  mv build/web-demo build/web/demo
  firebase deploy --only hosting --project "$PROJECT"
  echo "✓ Web app live at https://${PROJECT}.web.app"
  echo "✓ No-sign-in demo at https://${PROJECT}.web.app/demo/"
}

cmd_seed() {
  [ -f "$ENV_FILE" ] || { echo "✗ $ENV_FILE missing."; exit 1; }
  local secret; secret="$(grep '^SEED_SECRET=' "$ENV_FILE" | cut -d= -f2-)"
  [ -n "$secret" ] || { echo "✗ SEED_SECRET is empty in $ENV_FILE"; exit 1; }
  curl -fsS "${BASE}/seed?secret=${secret}"; echo
}

case "${1:-}" in
  env) cmd_env ;;
  rules) cmd_rules ;;
  storage) cmd_storage ;;
  functions) cmd_functions ;;
  web) cmd_web ;;
  seed) cmd_seed ;;
  all) cmd_env; cmd_rules; cmd_storage; cmd_functions; cmd_web; cmd_seed ;;
  *) sed -n '2,15p' "$0"; exit 1 ;;
esac
