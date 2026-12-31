#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Elhassane Mehdioui

# Makes the disk image people download: builds, signs and notarizes the app and
# the image, then checks both the way another Mac would. Publishes nothing.
#
# Needs a Developer ID Application certificate in the keychain, and the
# notarization key in the environment (see Tools/notarize.sh).
#
# --unsigned makes a release without Apple. macOS stops it on first launch and
# people have to allow it in System Settings, so the notes explain how.
set -euo pipefail
cd "$(dirname "$0")/.."

UNSIGNED=0
[[ "${1:-}" == "--unsigned" ]] && UNSIGNED=1
export NOOK_PUBLIC_BUILD=1

if (( ! UNSIGNED )); then
    if ! security find-identity -v -p codesigning | grep -q 'Developer ID Application'; then
        print -u2 "No Developer ID Application certificate in the keychain. Other Macs would block this app."
        print -u2 "Get one from the Apple Developer Program, or use --unsigned to release without Apple."
        exit 1
    fi
    export REQUIRE_NOTARIZATION=1
    if [[ -z "${NOTARY_API_KEY_P8:-}" || -z "${NOTARY_KEY_ID:-}" || -z "${NOTARY_ISSUER_ID:-}" ]]; then
        print -u2 "The notarization key is not in the environment. Tools/notarize.sh lists what it needs."
        exit 1
    fi
fi

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
if ! grep -q "^## \[$VERSION\]" CHANGELOG.md; then
    print -u2 "CHANGELOG.md has no notes for $VERSION."
    exit 1
fi
APP="build/stage/Nook.app"
IMAGE="dist/Nook-$VERSION.dmg"
NOTES="dist/Nook-$VERSION-notes.md"

./build.sh
(( UNSIGNED )) || ./Tools/notarize.sh "$APP"
./Tools/make-dmg.sh
hdiutil verify -quiet "$IMAGE"

codesign --verify --deep --strict "$APP"
if codesign -d -r- "$APP" 2>&1 | grep -qE '^(# )?designated => identifier "[^"]+"$'; then
    print -u2 "This build trusts any program that uses Nook's identifier. It cannot be published."
    exit 1
fi

if (( ! UNSIGNED )); then
    ./Tools/notarize.sh "$IMAGE"
    spctl --assess --type execute --verbose "$APP"
    xcrun stapler validate "$IMAGE"
fi

CHECKSUM="$(shasum -a 256 "$IMAGE" | awk '{print $1}')"
{
    awk -v start="## [$VERSION]" 'index($0, start) == 1 { on = 1; next } /^## \[/ { on = 0 } on' CHANGELOG.md
    if (( UNSIGNED )); then
        print "\n### Opening Nook the first time"
        print "Apple has not checked this download, so macOS stops it once."
        print
        print "1. Open the disk image and drag Nook to Applications."
        print "2. Open Nook. macOS says it could not check the app. Click Done, not Move to Trash."
        print "3. Open System Settings, then Privacy & Security, and scroll down to the note about Nook. Click Open Anyway and confirm with your password."
    fi
    print "\n### Checksum"
    print "SHA-256 of \`${IMAGE:t}\`: \`$CHECKSUM\`"
} > "$NOTES"
echo "✓ $IMAGE and $NOTES are ready. Nothing was published."
