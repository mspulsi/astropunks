#!/bin/bash
# Builds the CoopBLE GDExtension (tickets 09 and 21) for macOS and iOS into
# game/addons/coop_ble/bin/. Run from anywhere:  native/coop_ble/build.sh
# Needs Xcode. Fetches godot-cpp (branch 4.5, forward compatible with Godot 4.7)
# and SCons into build/ (git-ignored) the first time.
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../.. && pwd)"
SCONS="$ROOT/build/tools/venv/bin/scons"
if [ ! -x "$SCONS" ]; then
	python3 -m venv "$ROOT/build/tools/venv"
	"$ROOT/build/tools/venv/bin/pip" install -q scons
fi
if [ ! -d "$ROOT/build/godot-cpp" ]; then
	git clone -q --depth 1 --branch 4.5 https://github.com/godotengine/godot-cpp.git "$ROOT/build/godot-cpp"
fi
JOBS=$(sysctl -n hw.ncpu)
BIN="$ROOT/game/addons/coop_ble/bin"
mkdir -p "$BIN" "$ROOT/build/coop_ble"

for target in template_debug template_release; do
	"$SCONS" -j"$JOBS" platform=macos arch=arm64 target=$target build_profile=build_profile.json
	"$SCONS" -j"$JOBS" platform=ios arch=arm64 target=$target build_profile=build_profile.json
	# One static library per target: CoopBLE plus godot-cpp, then an xcframework.
	merged="$ROOT/build/coop_ble/merged/libcoop_ble.ios.$target.a"
	mkdir -p "$(dirname "$merged")"
	libtool -static -o "$merged" "$ROOT/build/coop_ble/libcoop_ble.ios.$target.a" \
		"$ROOT/build/godot-cpp/bin/libgodot-cpp.ios.$target.arm64.a"
	rm -rf "$BIN/libcoop_ble.ios.$target.xcframework"
	xcodebuild -create-xcframework -library "$merged" -output "$BIN/libcoop_ble.ios.$target.xcframework" > /dev/null
done
echo "Built into $BIN"
