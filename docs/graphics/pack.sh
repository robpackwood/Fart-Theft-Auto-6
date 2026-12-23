#!/bin/bash
# Run a camera test against the signed PCK. Only the camera script is external.
# Same isolated folder layout as overnight/run.sh for frame comparison.
set -eu
cd "$(dirname "$0")/../.."
tag=${1:?profile}
scene=${2:?camera path}
app=${3:-"dist/Gas City - Metal HD 8.2.app"}
[[ $tag =~ ^[a-zA-Z0-9_]+$ ]] || exit 2
case "$scene" in cards|continuity|rail_review|pod_fit|palace_fit|pizza_fit|cast_fit|likeness_fit|material_fit|venue_fit|suite_fit|plume_fit|event_fit|finish_fit) ;; *) exit 2;; esac
profile="$PWD/.build-tools/overnight/current/.build-tools/test-runs/$tag"
mkdir -p "$profile/Library/Application Support"
export HOME="$profile" CFFIXED_USER_HOME="$profile"
# The game pack contains no developer scripts. Inline the shared camera
# setup and check user:// against this profile before loading main.tscn.
driver="$profile/camera.gd"
sed -e '/^func run()/,$d' -e 's|var base:=ProjectSettings.*|var base:=OS.get_environment("CFFIXED_USER_HOME").simplify_path()\n	if not "/.build-tools/test-runs/" in base:\n		quit(2)\n		return false|' docs/overnight/fleet.gd >"$driver"
if [[ "$scene" == palace_fit || "$scene" == pizza_fit || "$scene" == cast_fit || "$scene" == likeness_fit || "$scene" == material_fit || "$scene" == venue_fit || "$scene" == suite_fit || "$scene" == plume_fit || "$scene" == event_fit || "$scene" == finish_fit ]];then
    sed -n '/^func shot(/,/^func run()/{ /^func run()/!p; }
        /^func finish()/,$p' docs/overnight/pod_fit.gd >>"$driver"
fi
tail -n +2 "docs/overnight/$scene.gd" >>"$driver"
log="$profile/results.txt"
.build-tools/native/Godot.app/Contents/MacOS/Godot --main-pack "$app/Contents/Resources/Gas City.pck" \
    --windowed --resolution 2560x1440 --disable-vsync --audio-driver Dummy --log-file "$profile/engine.log" \
    --quit-after 9000 --script "$driver" -- --skip-warmup "${@:4}" >"$log" 2>&1 || { tail -16 "$log"; exit 1; }
tail -9 "$log"
if grep -Eq '^(ERROR:|SCRIPT ERROR|SHADER ERROR|FAIL )' "$log";then exit 1;fi
grep -q '^PASS ' "$log"
