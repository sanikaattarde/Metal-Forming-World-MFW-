#!/bin/sh
# Stops an App Store archive whose compiled code holds the home folder of the
# computer that builds it, and so a user name (DEF-07, SEC-CHK-09). A build
# phase of the Runner target. Only an archive of the prod environment is
# checked, so builds for a developer's own phone are not affected.
set -eu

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

[ "${ACTION:-}" = 'install' ] && [ "$(setting MFW_ENV)" = 'prod' ] || exit 0

app="$TARGET_BUILD_DIR/$WRAPPER_NAME"
copy=$(mktemp)
trap 'rm -f "$copy"' EXIT
found=$(
  LC_ALL=C grep -rlaF "$HOME/" "$app" | while IFS= read -r file; do
    # The app's own file still lists where its debug symbols are. Xcode strips
    # that list after this phase, so what counts is a copy without it.
    strip -S -o "$copy" "$file" 2>/dev/null || cp "$file" "$copy"
    if LC_ALL=C grep -qaF "$HOME/" "$copy"; then
      printf '%s\n' "${file#"$app/"}"
    fi
  done
)
if [ -n "$found" ]; then
  # Xcode shows a line that starts with "error:" as a build error.
  printf '%s\n' "$found" | sed "s|^|error: holds this computer's home folder: |" >&2
  echo 'error: build the archive as app/README.md says (iOS release archive)' >&2
  exit 1
fi
