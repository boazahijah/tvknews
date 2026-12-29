#!/usr/bin/env bash
# Builds the signed Google Play release bundle (AAB) for Arasiyal Seithi.
#
# Usage:
#   scripts/build_play_release.sh [path/to/env.json] [--skip-tests]
#
# Requirements (never committed to git):
#   app/env.json                  SUPABASE_URL + SUPABASE_ANON_KEY for --dart-define
#   app/android/key.properties    upload-keystore passwords + alias (see key.properties.example)
#   app/android/app/upload-keystore.jks
#
# Safety checks: refuses to build if the upload keystore is missing or if the
# Google TEST AdMob IDs are still configured (a Play release must use real IDs).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/app"
ENV_FILE="$APP/env.json"
SKIP_TESTS=0

for arg in "$@"; do
  case "$arg" in
    --skip-tests) SKIP_TESTS=1 ;;
    *) ENV_FILE="$arg" ;;
  esac
done

KEY_PROPS="$APP/android/key.properties"
MANIFEST="$APP/android/app/src/main/AndroidManifest.xml"
APP_CONFIG="$APP/lib/config/app_config.dart"
TEST_ADMOB_ID="ca-app-pub-3940256099942544"

fail() { echo "ERROR: $*" >&2; exit 1; }

[[ -f "$ENV_FILE" ]] || fail "missing $ENV_FILE (copy env.example and fill SUPABASE_URL / SUPABASE_ANON_KEY)"
[[ -f "$KEY_PROPS" ]] || fail "missing $APP/android/key.properties (see app/android/key.properties.example)"

STORE_FILE="$(sed -n 's/^storeFile=//p' "$KEY_PROPS" | tr -d '\r')"
[[ -n "$STORE_FILE" ]] || fail "storeFile is empty in $KEY_PROPS"
[[ -f "$APP/android/app/$STORE_FILE" ]] || fail "upload keystore not found: app/android/app/$STORE_FILE"

if grep -q "$TEST_ADMOB_ID" "$MANIFEST" "$APP_CONFIG"; then
  fail "Google TEST AdMob IDs are still configured. Replace them with your real AdMob app ID + banner unit ID before building a Play release."
fi

python3 - "$ENV_FILE" <<'PY' || fail "env file must contain non-empty SUPABASE_URL and SUPABASE_ANON_KEY"
import json, sys
data = json.load(open(sys.argv[1]))
assert str(data.get("SUPABASE_URL", "")).strip()
assert str(data.get("SUPABASE_ANON_KEY", "")).strip()
PY

cd "$APP"
if [[ "$SKIP_TESTS" -eq 0 ]]; then
  echo "==> flutter analyze"
  flutter analyze
  echo "==> flutter test"
  flutter test
fi

echo "==> flutter build appbundle --release"
flutter build appbundle --release --dart-define-from-file="$ENV_FILE"

AAB="$APP/build/app/outputs/bundle/release/app-release.aab"
[[ -f "$AAB" ]] || fail "AAB was not produced at $AAB"

echo
echo "Signed AAB: $AAB"
ls -lh "$AAB"
echo
echo "Signing certificate:"
keytool -printcert -jarfile "$AAB" 2>/dev/null | grep -E "Owner:|Valid from:" | head -2 || true
echo
echo "Next: upload app-release.aab in Play Console → Production → Create new release."
