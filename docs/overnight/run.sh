#!/bin/bash
# Usage from project root: bash docs/overnight/run.sh baseline|cars|current|checks|oldrail|oldstock TAG SCRIPT [flags]
# Example: bash docs/overnight/run.sh current fleet1 docs/overnight/fleet.gd
set -eu
cd "$(dirname "$0")/../.."
edition=${1:?choose baseline or current}
tag=${2:?choose a new name for the test}
script=${3:?pass a relative Godot script path}
shift 3
[[ $edition = baseline || $edition = cars || $edition = oldrail || $edition = oldstock || $edition = current || $edition = checks ]] && [[ $tag =~ ^[[:alnum:]_-]+$ ]] || exit 2
base="$PWD/.build-tools/overnight/$edition"
source="$PWD/.build-tools/native/release"
if [[ ! -f "$base/project.godot" ]]; then
    mkdir -p "$base"
    cp -cR "$source"/{.godot,assets,scripts,main.tscn,project.godot} "$base/"
    cp -cR tests "$base/"
    if [[ $edition = oldstock ]]; then grep -q 'config/version="3.8.14"' "$base/project.godot"; fi
    if [[ $edition = cars ]]; then grep -q 'config/version="3.8.1"' "$base/project.godot"; fi
fi
if [[ $edition = current || $edition = checks || $edition = oldrail ]]; then
    rsync -a scripts/ "$base/scripts/"
    rsync -a assets/ "$base/assets/"
    rsync -a tests/ "$base/tests/"
    cp project.godot main.tscn "$base/"
    if [[ $edition = oldrail ]]; then
        # Freeze the pre-rail builders and the matching rolling stock.
        # Every other asset and the camera path come from the current game.
        cp "$PWD"/.build-tools/overnight/baseline/scripts/{rail_civil.gd,skyrail.gd,metro_line.gd,metro_stock.gd,metro_window.gdshader,rail_finish.gdshader} "$base/scripts/"
    fi
fi
sed -i '' 's|window/size/mode=3|window/size/mode=0|' "$base/project.godot"
for folder in overnight detail cinema cast; do
    mkdir -p "$base/docs/$folder"
    cp docs/$folder/*.gd "$base/docs/$folder/"
done
profile="$base/.build-tools/test-runs/$tag"
mkdir -p "$profile/Library/Application Support"
home="$profile"
if [[ $script = tests/rush.gd ]]; then
    home="$profile/rush/appdata"
    mkdir -p "$home/Library/Application Support"
fi
export HOME="$home" CFFIXED_USER_HOME="$home"
engine=".build-tools/native/Godot.app/Contents/MacOS/Godot"
opt=(--windowed --resolution 2560x1440 --disable-vsync --quit-after 9000)
case "$script" in
  # These checks use fixed pixel swatches. Match Test-GasCity.ps1 so
  # the jaw sample includes the lips on a Retina screen.
  tests/portrait_render.gd) opt=(--windowed --resolution 432x270 --max-fps 60 --quit-after 9000);;
  tests/motor_render.gd|tests/skyline_render.gd|tests/title_render.gd|tests/harbor_render.gd|tests/patrol_render.gd|tests/surfaces.gd|tests/street_render.gd|tests/restaurant_render.gd) opt=(--windowed --resolution 1600x900 --max-fps 60 --quit-after 9000);;
  tests/junctions.gd) if [[ " $* " = *" --check-junctions "* ]]; then opt=(--windowed --resolution 1600x900 --max-fps 60 --quit-after 9000); else opt=(--headless --single-threaded-scene --max-fps 60 --quit-after 3200); fi;;
  tests/*) opt=(--headless --single-threaded-scene --max-fps 60 --quit-after 3200);;
  *measure.gd) opt=(--windowed --resolution 2560x1440 --quit-after 9000);;
esac
log="$profile/results.txt"
code=0
warmup=(--skip-warmup)
if [[ $script = tests/title_render.gd ]]; then warmup=(); fi
"$engine" --path "$base" --audio-driver Dummy --log-file "$profile/engine.log" "${opt[@]}" --script "res://$script" -- ${warmup[@]+"${warmup[@]}"} "$@" >"$log" 2>&1 || code=$?
head -3 "$log"
grep -E '^(SCRIPT ERROR|SHADER ERROR|ERROR:|PASS |FAIL |WARNING:.*leaked|Window |Daylight |Rain at night|Sunset |Vehicle |DATA |Metal |Mode )' "$log" | grep -v 'ret != noErr' | head -22 | cut -c1-188
tail -3 "$log" | cut -c1-177
if grep -E 'SCRIPT ERROR|SHADER ERROR|ERROR:|^FAIL ' "$log" |grep -vq 'ret != noErr'; then exit 1; fi
if [[ $script = tests/bake_doors.gd ]]; then
    grep -q '^Baked 11 vehicles' "$log" || exit 1
elif [[ $script != *measure.gd ]] && ! grep -q '^PASS ' "$log";then exit 1;fi
exit "$code"
