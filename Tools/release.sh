#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Elhassane Mehdioui

# Makes the disk image people download: builds, signs and notarizes the app and
# the image, then checks both the way another Mac would. Publishes nothing.
#
# Needs a Developer ID Application certificate in the keychain, and the
# notarization key in the environment (see Tools/notarize.sh).
#
# --local stops short of Apple: an image for trying on your own Mac. Other
# Macs will block it.
set -euo pipefail
cd "$(dirname "$0")/.."

LOCAL=0
[[ "${1:-}" == "--local" ]] && LOCAL=1

if (( ! LOCAL )); then
    if ! security find-identity -v -p codesigning | grep -q 'Developer ID Application'; then
        print -u2 "No Developer ID Application certificate in the keychain. Other Macs would block this app."
        print -u2 "Get one from the Apple Developer Program, or use --local to try the image yourself."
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

./build.sh
(( LOCAL )) || ./Tools/notarize.sh "$APP"
./Tools/make-dmg.sh
hdiutil verify -quiet "$IMAGE"

if (( LOCAL )); then
    echo "✓ $IMAGE is ready to try on this Mac. Do not share it: other Macs will block it."
else
    ./Tools/notarize.sh "$IMAGE"
    spctl --assess --type execute --verbose "$APP"
    xcrun stapler validate "$IMAGE"
    echo "✓ $IMAGE is ready to publish."
fi
shasum -a 256 "$IMAGE"
