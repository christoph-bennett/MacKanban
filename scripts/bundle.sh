#!/bin/sh
# Builds MacKanban.app into build/ from the SwiftPM executable, without Xcode.
# Signed with the Apple Development certificate from the keychain when there is a
# valid one: macOS ties grants such as the Launch at login approval to the code
# signature, and an ad-hoc signature changes with every build, so an install can
# lose them. Without a usable certificate it falls back to ad-hoc signing, loudly.
# MACKANBAN_SIGN_IDENTITY=<name or hash> picks another identity.
# Notarised distribution needs a Developer ID.
set -e
cd "$(dirname "$0")/.."
CONFIG="${1:-release}"
swift build -c "$CONFIG" --product MacKanban
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

APP=build/MacKanban.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# The build number counts the commits, so About shows how far the app has come.
# Outside a git checkout, Info.plist's own number stays.
if BUILD="$(git rev-list --count HEAD 2>/dev/null)"; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD" "$APP/Contents/Info.plist"
fi
cp "$BIN_DIR/MacKanban" "$APP/Contents/MacOS/MacKanban"
# Made by scripts/make-icon.sh from the artwork (scripts/icon-artwork.swift draws it).
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
# The About panel shows it under the copyright: the link to the author's GitHub profile.
cp Resources/Credits.rtf "$APP/Contents/Resources/"
# KeyboardShortcuts' texts (ADR 0006); without them its recorder crashes.
cp -R "$BIN_DIR/KeyboardShortcuts_KeyboardShortcuts.bundle" "$APP/Contents/Resources/"

IDENTITY="${MACKANBAN_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -1)}"
CERTS="$(mktemp -d)"
trap 'rm -rf "$CERTS"' EXIT
if [ -n "$IDENTITY" ] && codesign --force --sign "$IDENTITY" "$APP" 2>"$CERTS/sign.err"; then
  # The signing certificate's expiry, read from the signed app: warn a month ahead.
  # Informational only: a failure here must not stop the build.
  APP_ABS="$PWD/$APP"
  (cd "$CERTS" && codesign -d --extract-certificates "$APP_ABS" 2>/dev/null) || true
  if [ -f "$CERTS/codesign0" ] && EXPIRES="$(openssl x509 -inform der -in "$CERTS/codesign0" -noout -enddate 2>/dev/null | sed 's/notAfter=//')" && [ -n "$EXPIRES" ]; then
    if ! openssl x509 -inform der -in "$CERTS/codesign0" -noout -checkend 2592000 >/dev/null 2>&1; then
      echo "WARNING: the signing certificate expires on $EXPIRES (within 30 days). After that the build is" >&2
      echo "         signed ad-hoc, and grants such as Launch at login may reset at every install." >&2
    fi
    echo "Signed with $IDENTITY (certificate valid until $EXPIRES)"
  else
    echo "Signed with $IDENTITY"
  fi
else
  codesign --force --sign - "$APP"
  if [ -n "$IDENTITY" ]; then REASON="could not sign with \"$IDENTITY\""; else REASON="no valid Apple Development certificate in the keychain"; fi
  echo "WARNING: signed ad-hoc ($REASON)." >&2
  [ -s "$CERTS/sign.err" ] && sed 's/^/         codesign: /' "$CERTS/sign.err" >&2
  echo "         Grants such as Launch at login may reset on every install." >&2
fi
echo "Built $APP"
