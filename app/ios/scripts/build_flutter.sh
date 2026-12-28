#!/bin/sh
# Builds the Dart code of the app: the first build phase of the Runner target.
# A release or profile build first gives Flutter's generated plugin registrant
# an address without this computer's folder path (DEF-07,
# tool/registrant_address.dart).
set -eu

if [ "${CONFIGURATION:-}" != 'Debug' ]; then
  "$FLUTTER_ROOT/bin/cache/dart-sdk/bin/dart" \
    "$SRCROOT/../tool/registrant_address.dart" "$SRCROOT/.."
fi

exec /bin/sh "$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" build
