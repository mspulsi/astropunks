#!/bin/bash
# Builds the next Astropunks TestFlight build and uploads it to App Store Connect.
#   tools/testflight.sh
# Raises the build number (application/version in the git-ignored
# game/export_presets.cfg), exports the App Store build to build/testflight/,
# and uploads it with the App Store Connect API key.
# Needs, on this Mac only (never committed):
#   ~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8   the API key
#   ~/.appstoreconnect/astropunks.env                  ASC_KEY_ID=... and ASC_ISSUER_ID=...
set -euo pipefail
cd "$(dirname "$0")/.."
source ~/.appstoreconnect/astropunks.env
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
PRESETS=game/export_presets.cfg

build=$(sed -n 's/^application\/version="\([0-9]*\)"$/\1/p' "$PRESETS")
next=$((build + 1))
sed -i '' "s/^application\/version=\"$build\"$/application\/version=\"$next\"/" "$PRESETS"
version=$(sed -n 's/^application\/short_version="\(.*\)"$/\1/p' "$PRESETS")
echo "Building Astropunks $version ($next)"

rm -rf build/testflight && mkdir -p build/testflight
"$GODOT" --headless --path game --export-release "iOS" "../build/testflight/Astropunks.ipa" > build/testflight/export.log 2>&1 \
	|| { echo "Export failed; see build/testflight/export.log"; exit 1; }
xcrun altool --upload-app -f "build/testflight/Astropunks.ipa" -t ios \
	--apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
echo "Uploaded $version ($next). It shows in TestFlight after Apple processes it (usually 5-30 minutes)."
