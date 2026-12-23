param(
    [string]$GodotExe = (Join-Path $PSScriptRoot '.build-tools\editor\Godot_v4.7.2-stable_win64.exe')
)

$editor = (Resolve-Path -LiteralPath $GodotExe -ErrorAction Stop).Path
& $editor --editor --path $PSScriptRoot
