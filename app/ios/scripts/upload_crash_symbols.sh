#!/bin/sh
# Uploads this build's symbol files (dSYMs) to Firebase Crashlytics (IOS-20,
# CFG-11). Without them Firebase holds iOS crashes as unprocessed and does
# not list them.
#
# The last build phase of the Runner target. It uploads only when the build
# sends crash reports, so local builds and CI upload nothing, and it stops the
# build when an upload that is needed cannot be made. The settings are the
# app's own build-time values, which Flutter hands to Xcode in DART_DEFINES
# (comma-separated, each one KEY=value in base64), since the app has no
# GoogleService-Info.plist.
set -eu

skip() {
  echo "Crashlytics symbols not uploaded: $1."
  exit 0
}

fail() {
  # Xcode shows a line that starts with "error:" as a build error.
  echo "error: Crashlytics symbols not uploaded: $1." >&2
  exit 1
}

# The build-time value of $1, or nothing.
setting() (
  IFS=','
  for entry in ${DART_DEFINES:-}; do
    pair=$(printf '%s' "$entry" | base64 --decode)
    case "$pair" in
      "$1="*) printf '%s' "${pair#*=}" ;;
    esac
  done
)

[ "${PLATFORM_NAME:-}" = 'iphoneos' ] || skip 'this is not a device build'
[ "${CONFIGURATION:-}" != 'Debug' ] || skip 'debug builds make no symbol files'
[ "$(setting CFG_11_CRASH_REPORTING_ENABLED)" = 'true' ] ||
  skip 'crash reporting is off (CFG_11_CRASH_REPORTING_ENABLED)'

app_id=$(setting FIREBASE_IOS_APP_ID)
case "$app_id" in
  *:ios:*) ;;
  *)
    case "$(setting MFW_ENV)" in
      '' | local) skip 'a local build names no Firebase app' ;;
      *) fail 'FIREBASE_IOS_APP_ID is not an iOS app of Firebase' ;;
    esac
    ;;
esac

# Swift Package Manager keeps Firebase's tool with the package: under
# build/ios for a Flutter build, under DerivedData for one started in Xcode.
tool=''
for packages in \
  "${SRCROOT}/../build/ios/SourcePackages" \
  "${BUILD_DIR%/Build/*}/SourcePackages"; do
  candidate="$packages/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols"
  if [ -x "$candidate" ]; then
    tool=$candidate
    break
  fi
done
[ -n "$tool" ] || fail "Firebase's upload-symbols tool was not found"

# The app's own file is the one Firebase requires. The others, for the Dart
# code and the frameworks, make their function names readable.
[ -d "${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}" ] ||
  fail "the build made no ${DWARF_DSYM_FILE_NAME}"
set -- "${DWARF_DSYM_FOLDER_PATH}"/*.dSYM

"$tool" --app-id "$app_id" --platform ios -- "$@" ||
  fail "Firebase's upload-symbols tool failed. Check the connection and build again"
echo "Crashlytics symbols uploaded: $# files."
