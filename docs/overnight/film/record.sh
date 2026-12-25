#!/bin/bash
# Fixed-step gameplay recording. Copy the current game into a self-contained
# QA project. None of the scripts below run against the player's save location.
set -eu
cd "$(dirname "$0")/../../.."
scene=${1:?missing camera driver}
tag=${2:?missing name}
fps=${3:-40}
size=${4:-1920x1080}
shift 4
[[ $tag =~ ^[[:alnum:]_-]+$ && $scene =~ ^[[:alnum:]_-]+$ ]] || exit 2
work="$PWD/.build-tools/overnight/film"
base="$work/project"
negative="$work/negatives"
mkdir -p "$base" "$negative"
if [[ ! -f "$base/project.godot" ]];then
    cp -cR .build-tools/native/release/{.godot,assets,scripts,project.godot,main.tscn} "$base/"
fi
rsync -a scripts/ "$base/scripts/"
rsync -a assets/ "$base/assets/"
rsync -a tests/ "$base/tests/"
cp project.godot main.tscn "$base/"
[[ $size =~ ^[[:digit:]]+x[[:digit:]]+$ && $fps =~ ^[[:digit:]]+$ ]] || exit 2
# MovieWriter reads the project viewport before the OS window is sized.
sed -i '' "s|window/size/mode=3|window/size/mode=0|;s|window/size/viewport_width=.*|window/size/viewport_width=${size%x*}|;s|window/size/viewport_height=.*|window/size/viewport_height=${size#*x}|" "$base/project.godot"
mkdir -p "$base/production"
cp docs/overnight/film/*.gd "$base/production/"
# A retake must not inherit a mission checkpoint from the earlier pass.
mkdir -p "$base/.build-tools/test-runs"
profile=$(mktemp -d "$base/.build-tools/test-runs/$tag.XXXXXX")
# Reuse compiled shaders only. No saves or preferences are inherited.
data="$profile/Library/Application Support/Godot/app_userdata/Gas City"
mkdir -p "$data"
if [[ -d "$work/shader_cache" ]];then cp -cR "$work/shader_cache" "$data/";fi
export HOME="$profile" CFFIXED_USER_HOME="$profile"
engine=".build-tools/native/Godot.app/Contents/MacOS/Godot"
log="$work/$tag.log"
take="$negative/$tag.avi"
[[ ! -f "$take" ]] || { echo "Choose another take name for $take"; exit 1; }
code=0
"$engine" --path "$base" --windowed --resolution "$size" --disable-vsync --fixed-fps "$fps" --quit-after $((fps*136)) --write-movie "$take" --log-file "$profile/engine.log" --script "res://production/$scene.gd" -- --skip-warmup --capture-pest "$@" >"$log" 2>&1 || code=$?
head -5 "$log"
tail -9 "$log"
if grep -E 'SCRIPT ERROR|SHADER ERROR|ERROR:|FAIL ' "$log" |grep -v 'ret != noErr' |head -12|grep .;then exit 1;fi
[[ -s "$take" ]] || exit 1
exit "$code"
