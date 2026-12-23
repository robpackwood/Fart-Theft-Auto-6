#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
tag=${1:?provide a profile name}
script=${2:-route}
app=${3:-"dist/Gas City - Metal HD 8.2.app"}
[[ $tag =~ ^[a-zA-Z0-9_-]+$ && $script =~ ^[a-z_]+$ ]] || exit 2
flags=(--skip-warmup)
if [[ $script == waterfront ]];then
  script=route
  flags+=(--waterfront)
fi
profile="$PWD/.build-tools/graphics/profiles/$tag"
mkdir -p "$profile/Library/Application Support"
export HOME="$profile" CFFIXED_USER_HOME="$profile"
log="$profile/run.log"
test -f "$PWD/docs/graphics/$script.gd"
echo "Running $script in $tag"
# The release launcher ignores external scripts. Run the exact packaged
# content with the matching Godot build so we can instrument both routes.
.build-tools/native/Godot.app/Contents/MacOS/Godot --main-pack "$app/Contents/Resources/Gas City.pck" --windowed --resolution 2560x1440 --audio-driver Dummy --log-file "$profile/engine.log" --quit-after 18000 --script "$PWD/docs/graphics/$script.gd" -- "${flags[@]}" >"$log" 2>&1 || { tail -12 "$log";exit 1; }
grep -E '^(DATA |PASS |ERROR:|SHADER ERROR|SCRIPT ERROR)' "$log" |cut -c1-190|tail -15
if grep -Eq '^(ERROR:|SHADER ERROR|SCRIPT ERROR)' "$log";then exit 1;fi
grep -q '^PASS ' "$log"
