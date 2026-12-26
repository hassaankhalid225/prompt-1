#!/usr/bin/env bash
# Builds the signed bundle for Google Play. KEYSTORE (base64) and KEYSTORE_PASSWORD hold the key of
# tool/make_android_key.sh, SERVER_ENV the settings, BUILD_NUMBER a number that grows with every upload.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${KEYSTORE:?The key is missing: run tool/make_android_key.sh}" "${KEYSTORE_PASSWORD:?}" "${BUILD_NUMBER:?}"
mapfile -t defines < <(node tool/defines.js)
[ ${#defines[@]} -ge 3 ] || { echo "The settings of the server are not complete." >&2; exit 1; }
trap 'rm -f app/android/upload.jks app/android/key.properties' EXIT
umask 077
base64 -d <<< "$KEYSTORE" > app/android/upload.jks
printf 'storeFile=../upload.jks\nkeyAlias=upload\nstorePassword=%s\nkeyPassword=%s\n' "$KEYSTORE_PASSWORD" "$KEYSTORE_PASSWORD" > app/android/key.properties
cd app
flutter build appbundle --release --build-number="$BUILD_NUMBER" "${defines[@]}"
# Signed by our key, not by the one for tests.
bundle=build/app/outputs/bundle/release/app-release.aab
mark() { grep -oE 'SHA-?256: ?[0-9A-F:]+' | head -1 | grep -oE '[0-9A-F]{2}(:[0-9A-F]{2})+'; }
ours="$(keytool -list -v -keystore android/upload.jks -storepass "$KEYSTORE_PASSWORD" -alias upload | mark)"
theirs="$(keytool -printcert -jarfile "$bundle" | mark)"
[ -n "$ours" ] && [ "$ours" = "$theirs" ] || { echo "The bundle is not signed with the upload key." >&2; exit 1; }
echo "Ready: app/$bundle, number $BUILD_NUMBER"
