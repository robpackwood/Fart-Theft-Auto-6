#!/bin/bash
# Freeze a production folder so parallel gameplay edits never change a reel.
# The local dist folder inside the production stays separate until review.
set -eu
cd "$(dirname "$0")/../../.."
root="$PWD"
version=${1:?usage: bash docs/overnight/film/rebuild.sh 3.8.23 capture|edit|opening|phone|menu|verify}
action=${2:?specify a step}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
snapshot="$root/.build-tools/graphics/baseline${version//./}"
original="$root/.build-tools/overnight/cut-$version"
lot="$original-action"
work=.build-tools/overnight/film
prod=docs/overnight/film
voice="$root/.build-tools/native/voice-arm/bin/python"
if [[ "$action" == capture && ! -d "$lot" ]];then
    grep -Fqx "config/version=\"$version\"" "$snapshot/project.godot"
    mkdir -p "$lot"/{docs/overnight,dist,.build-tools/native,.build-tools/afterhours} "$lot/$work"
    cp -cR "$snapshot"/{assets,scripts,project.godot,main.tscn} tests "$lot/"
    cp -cR "$prod" "$lot/docs/overnight/"
    cp -cR docs/afterhours "$lot/docs/"
    ln -s "$snapshot" "$lot/.build-tools/native/release"
    ln -s "$root/.build-tools/native/Godot.app" "$lot/.build-tools/native/Godot.app"
    ln -s "$root/.build-tools/afterhours/video-tools" "$lot/.build-tools/afterhours/video-tools"
    # The original negatives were already captured from this exact version.
    # Keep them read-only in practice by using separate copy-on-write clones.
    if [[ -d "$original/$work/negatives" ]]; then
        cmp "$snapshot/project.godot" "$original/project.godot"
        mkdir -p "$lot/$work/negatives"
        for tag in aerial02 rain02 leads02 race02 run02 queen02 clock03 sal02 duck02 watt02 pod02; do
            if [[ -s "$original/$work/$tag.pass" && -s "$original/$work/negatives/$tag.avi" ]];then
                cp -c "$original/$work/negatives/$tag.avi" "$lot/$work/negatives/"
                cp "$original/$work/$tag.pass" "$lot/$work/"
            fi
        done
    fi
    if [[ -d "$snapshot/shader_cache" ]];then cp -cR "$snapshot/shader_cache" "$lot/$work/";fi
    if [[ -d "$work/voice" ]];then cp -cR "$work/voice" "$lot/$work/";fi
fi
cd "$lot"
grep -Fqx "config/version=\"$version\"" project.godot
export GAS_CITY_KOKORO="$root/.build-tools/airwaves/audio"
movie="dist/Gas City - The Final Cut"
take() {
    if [[ -f "$work/$2.pass" && -s "$work/negatives/$2.avi" ]];then return;fi
    echo "Recording $2 at $3 Hz"
    bash "$prod/record.sh" "$@" >"$work/$2.session" || { tail -18 "$work/$2.session";exit 1; }
    python3 -B "$prod/check_takes.py" "$2"
    grep 'frames at .*recorded in' "$work/$2.log" |tee "$work/$2.pass"
    test -s "$work/$2.pass"
}
case "$action" in
capture)
    take city aerial02 30 1920x1080 all
    take city rain02 30 1920x1080 night rain sky leader red crest span avenue river
    take street leads02 30 1920x1080 night rain leads
    take street race02 30 1920x1080 night rain jet
    take street run02 30 1920x1080 day bridge
    take pest queen02 30 1920x1080
    take heist clock03 40 1920x1080
    take deli sal02 40 1920x1080
    take ducks duck02 40 1920x1080
    take power watt02 40 1920x1080 man
    take power pod02 40 1920x1080 man pod
    take action hoops01 30 1920x1080 dash her day
    take action vows01 30 1920x1080 vows
    take action pier02 30 1920x1080 tank day
    take action close01 30 1920x1080 stunt her close
    take action fair02 30 1920x1080 fair night
    take action chase01 30 1920x1080 cops night rain her
    take action blast01 30 1920x1080 stunt
    take action altar02 30 1920x1080 altar
    take action units01 30 1920x1080 cops escort
    ;;
edit)
    python3 -B "$prod/check_takes.py"
    swift -module-cache-path .build-tools/overnight/swiftcache "$prod/ribbon.swift"
    "$voice" -B "$prod/booth.py"
    python3 -B "$prod/edit.py"
    python3 -B "$prod/edit.py" master
    "$voice" -B "$prod/mix.py"
    python3 -B "$prod/edit.py" deliver
    "$voice" -B "$prod/check.py"
    ;;
opening)
    python3 -B "$prod/check_takes.py" aerial02 sal02 leads02
    "$voice" -B "$prod/booth.py"
    python3 -B "$prod/edit.py" preview
    "$voice" -B "$prod/mix.py" preview
    python3 -B "$prod/edit.py" preview deliver
    ;;
menu)
    python3 -B "$prod/menu_movie.py"
    ;;
phone)
    python3 -B "$prod/iphone.py" 2>"$work/phone.log" || { tail -c 560 "$work/phone.log";exit 1; }
    ;;
verify)
    swiftc -parse-as-library -module-cache-path .build-tools/overnight/swiftcache "$prod/applePlayback.swift" -o "$work/avplayer"
    "$work/avplayer" "$movie.mp4"
    "$work/avplayer" "$movie - iPhone.mp4"
    ;;
*) exit 2;;
esac
