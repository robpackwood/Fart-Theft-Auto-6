param(
    [string]$GodotExe = (Join-Path $PSScriptRoot '.build-tools\editor\Godot_v4.7.2-stable_win64_console.exe'),
    [string]$WindowsTemplate = (Join-Path $PSScriptRoot '.build-tools\templates\windows_release_x86_64.exe'),
    [string]$OutputPath = '',
    [ValidateSet('Windows Desktop', 'macOS', 'macOS Metal')]
    [string]$Target = 'Windows Desktop',
    [string]$MacTemplate = (Join-Path $PSScriptRoot '.build-tools\templates\macos.zip')
)

$ErrorActionPreference = 'Stop'
$godot = (Resolve-Path -LiteralPath $GodotExe).Path
$project = $PSScriptRoot
$bundleWindows = (-not $OutputPath) -and $Target -eq 'Windows Desktop'
if (-not $OutputPath) {
    $OutputPath = switch ($Target) {
        'macOS Metal' { 'dist\GasCity-OpenCity-Mac.zip' }
        'macOS' { 'dist\GasCity-OpenCity-GL-Mac.zip' }
        default { 'dist\GasCity-OpenCity-Windows\GasCity-OpenCity.exe' }
    }
}
$output = [IO.Path]::GetFullPath($OutputPath, $project)
New-Item -ItemType Directory -Force (Split-Path $output) | Out-Null
# Gallery screenshots and audio previews are output, not game assets.
if ($bundleWindows -or (Split-Path $output) -eq (Join-Path $project 'dist')) {
    $marker = Join-Path $project 'dist\.gdignore'
    if (-not (Test-Path -LiteralPath $marker)) {
        New-Item -ItemType File -Path $marker | Out-Null
    }
}

$mac = $Target -in 'macOS','macOS Metal'
$localTemplate = if ($mac) { $MacTemplate } else { $WindowsTemplate }
$template = $null
if ($localTemplate -and (Test-Path -LiteralPath $localTemplate)) {
    $template = (Resolve-Path -LiteralPath $localTemplate).Path.Replace('\','/')
}
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
try {
    # Keep the headless editor's settings and documentation cache with the build tools.
    # Use the regular Godot profile when looking up an installed export template.
    if ($template) {
        $env:APPDATA = Join-Path $project '.build-tools\export-profile\appdata'
        $env:LOCALAPPDATA = Join-Path $project '.build-tools\export-profile\local'
        New-Item -ItemType Directory -Force $env:APPDATA, $env:LOCALAPPDATA | Out-Null
    }
    & $godot --headless --path $project --editor --import
    if ($LASTEXITCODE -ne 0) { throw 'Godot import failed.' }

    if ($template) {
        $preset = Join-Path $project 'export_presets.cfg'
        $original = [IO.File]::ReadAllText($preset)
        try {
            $section = switch ($Target) {
                'macOS Metal' { '[preset.2.options]' }
                'macOS' { '[preset.1.options]' }
                default { '[preset.0.options]' }
            }
            $start = $original.IndexOf($section)
            if ($start -lt 0) { throw "Missing $section in export_presets.cfg" }
            $end = $original.IndexOf('[preset.', $start + $section.Length)
            if ($end -lt 0) { $end = $original.Length }
            $slot = 'custom_template/release=""'
            $index = $original.IndexOf($slot, $start, $end - $start)
            if ($index -lt 0) { throw "Missing release template setting for $Target" }
            $patched = $original.Insert($index + $slot.Length - 1, $template)
            # The same macOS archive holds both universal binaries.
            if ($mac) {
                $debug = 'custom_template/debug=""'
                $other = $original.IndexOf($debug, $start, $end - $start)
                if ($other -ge 0) { $patched = $patched.Insert($other + $debug.Length - 1, $template) }
            }
            [IO.File]::WriteAllText($preset, $patched)
            & $godot --headless --path $project --export-release $Target $output
            if ($LASTEXITCODE -ne 0) { throw "$Target export failed." }
        } finally {
            [IO.File]::WriteAllText($preset, $original)
        }
    } else {
        & $godot --headless --path $project --export-release $Target $output
        if ($LASTEXITCODE -ne 0) { throw "$Target export failed." }
    }
} finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
}
if ($Target -eq 'Windows Desktop') {
    # Keep the large audio and texture archive outside the PE executable.
    # Copy only this build and its notices into the downloadable ZIP.
    $pack = [IO.Path]::ChangeExtension($output, '.pck')
    if (!(Test-Path -LiteralPath $pack -PathType Leaf)) { throw "Missing game data $pack" }
    if ($bundleWindows) {
        $archive = Join-Path $project 'dist\GasCity-OpenCity-Windows.zip'
        $items = @($output, $pack, (Join-Path $project 'assets\ART-CREDITS.txt'), (Join-Path $project 'GODOT-NOTICES.txt'))
        $stream = [IO.File]::Open($archive, [IO.FileMode]::Create, [IO.FileAccess]::Write)
        try {
            $zip = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($item in $items) {
                    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                        $zip, $item, [IO.Path]::GetFileName($item), [IO.Compression.CompressionLevel]::Fastest
                    ) | Out-Null
                }
            } finally {
                $zip.Dispose()
            }
        } finally {
            $stream.Dispose()
        }
        Get-Item -LiteralPath $archive
    }
    Get-Item -LiteralPath $pack
}
Get-Item -LiteralPath $output


