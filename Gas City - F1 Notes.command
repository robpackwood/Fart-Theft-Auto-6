#!/bin/zsh
set -eu
cd "${0:A:h}"
godot=".build-tools/native/Godot.app/Contents/MacOS/Godot"
if [[ ! -x "$godot" ]]; then
    godot="/Applications/Godot.app/Contents/MacOS/Godot"
fi
if [[ ! -x "$godot" ]]; then
    print -u2 "Gas City needs the Godot 4.7 editor in Applications or .build-tools/native."
    exit 1
fi
print 'Gas City    F1 saves a screenshot with a note. Shift+F1 opens Controls.'
print 'Type a note and press Return to save it locally. Esc cancels.'
exec "$godot" --path "$PWD" "$@"
