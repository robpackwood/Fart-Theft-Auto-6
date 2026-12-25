param(
    [string[]]$Suite = @(),
    [switch]$CheckDevNotes,
    [switch]$CheckJunctions,
    [ValidateSet('gl_compatibility','forward_plus')][string]$CheckGraphics,
    [ValidateRange(0,8)][int]$DriveLaps = 0,
    [ValidateRange(0,8)][int]$SimulateLaps = 0,
    [string]$GodotExe,
    [switch]$FullscreenDrive,
    [switch]$CheckPresentation
)

$ErrorActionPreference = 'Stop'
if (-not $GodotExe) {
    $GodotExe = if ($IsMacOS) {
        Join-Path $PSScriptRoot '.build-tools/native/Godot.app/Contents/MacOS/Godot'
    } else {
        Join-Path $PSScriptRoot '.build-tools/editor/Godot_v4.7.2-stable_win64_console.exe'
    }
}
$godot = (Resolve-Path -LiteralPath $GodotExe).Path
$run = Join-Path $PSScriptRoot ('.build-tools\test-runs\' + [Guid]::NewGuid().ToString('N'))
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
$previousHome = $env:HOME
$previousFixedHome = $env:CFFIXED_USER_HOME
$options = @('--headless', '--audio-driver', 'Dummy', '--path', $PSScriptRoot)
try {
    $suites = @('cast','heist_floor','swim_stroke','burglary','pest_control','forecast','critical_ass','draft_program','pond_flock','story_log','phone','open_jobs','atlas','copies','races','single','editions','finale','story', 'curb_pickup', 'sprint', 'gear', 'preparation', 'menu', 'tootorial', 'drive', 'chase_camera', 'impacts', 'wrecks', 'street_objects', 'street_visibility', 'panic', 'dash', 'air', 'locals', 'audio', 'dial_drive', 'records', 'street', 'island', 'portraits', 'detail', 'principals', 'wardrobe', 'performers', 'step_transition', 'locomotion', 'render_report', 'lighting', 'lighting_forward', 'city_clock', 'weather', 'rush', 'harbor', 'tide', 'push', 'nitrous', 'garage', 'recycle', 'continuity', 'fleet', 'pursuit', 'dispatch', 'witness_call', 'foot_patrol', 'motor_pool', 'alibi', 'takeover', 'pranks', 'burritos', 'counters', 'walk_in', 'open_city', 'lifts', 'boarding', 'thresholds', 'shifts', 'bungalow', 'quick_bites', 'midway', 'riot', 'stunt', 'timetable', 'metro', 'pier', 'getaway', 'boxing', 'club', 'tax', 'booth', 'broad_phase', 'junctions', 'frame_history', 'coast_lanes', 'coast_drive', 'street_guide', 'traffic_flow', 'footwork', 'photo', 'directory', 'roadside', 'lunch', 'kitchen', 'lunch_drive', 'venues')
    $suites += @('bumper', 'cabin_motion', 'convoy', 'driver_attention', 'lamp_power', 'manifold', 'pressings',
        'sidespray', 'suspension', 'traffic_cabins', 'traffic_ride', 'tumbling', 'wheel_travel', 'windscreen')
    $modes = @($CheckDevNotes, $CheckJunctions, $CheckGraphics, $DriveLaps, $SimulateLaps, $CheckPresentation) | Where-Object { $_ }
    if (@($modes).Count -gt 1) { throw 'Choose a single test mode per run.' }
    if ($Suite.Count) {
        if (@($modes).Count) { throw 'Use Suite on its own to filter the standard headless tests.' }
        foreach ($requested in $Suite) {
            if ($requested -notin $suites) { throw "Unknown suite name $requested" }
        }
        $suites = @($suites | Where-Object { $_ -in $Suite })
    }
    if ($FullscreenDrive -and -not ($DriveLaps -or $CheckPresentation)) { throw 'Use -FullscreenDrive with -DriveLaps or -CheckPresentation.' }
    $display = @('--windowed', '--resolution', '800x450')
    $screen = '--drive-windowed'
    if ($FullscreenDrive) {
        $display = @('--fullscreen')
        $screen = '--drive-fullscreen'
    }
    if ($CheckPresentation) { $suites = @('presentation') }
    if ($CheckDevNotes) { $suites = @('dev_notes') }
    if ($DriveLaps -gt 0 -or $SimulateLaps -gt 0) { $suites = @('endurance') }
    if ($CheckJunctions) { $suites = @('junctions') }
    if ($CheckGraphics) {
        $suites = @('surfaces','title_render','trailer_render','street_render','sky_weather_render','skyline_render','glazing_render','crown_render','motor_render','traffic_render','portrait_render','wardrobe','restaurant_render','patrol_render','harbor_render')
        $suites += @('cluster_render', 'crumple_render', 'driving_pose_render', 'eye_render', 'smile_render', 'wrist_render', 'cotton_render', 'headlamp_render',
            'lamp_return_render', 'railbed_render', 'plume_render', 'rain_render', 'bridge_render', 'condenser_render', 'lamps_render', 'manifold_render', 'object_values', 'optics_render',
            'pavement_render', 'gutter_render', 'reflected_floors', 'shop_render', 'shutter_render', 'sidespray_render', 'tire_render', 'laminate_render', 'wipers_render')
    }
    $failed = @()
    foreach ($suite in $suites) {
        Write-Output "Testing $suite"
        $profile = Join-Path $run $suite
        if ($IsMacOS) {
            # Godot and Foundation can consult different home paths.
            $env:HOME = $profile
            $env:CFFIXED_USER_HOME = $profile
            New-Item -ItemType Directory -Force -Path (Join-Path $profile 'Library/Application Support') | Out-Null
        } else {
            $env:APPDATA = Join-Path $profile 'appdata'
            $env:LOCALAPPDATA = Join-Path $profile 'local'
            New-Item -ItemType Directory -Force -Path $env:APPDATA, $env:LOCALAPPDATA | Out-Null
        }
        if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.godot\imported'))) {
            & $godot @options --editor --import
            if ($LASTEXITCODE -ne 0) { throw 'Godot asset import failed.' }
        }
        $log = Join-Path $profile 'test.log'
        # A script error can leave the engine running, or return exit code zero.
        # Bound the frame count and require an explicit pass from the suite.
        $script = if ($suite -eq 'lighting_forward') { 'lighting' } else { $suite }
        $method = if ($suite -eq 'lighting_forward') { 'forward_plus' } else { 'gl_compatibility' }
        if ($CheckDevNotes) {
            & $godot --path $PSScriptRoot --audio-driver Dummy --log-file $log --windowed --resolution 1280x720 --max-fps 60 --quit-after 180 --script res://tests/dev_notes.gd -- --skip-warmup
        } elseif ($CheckGraphics) {
            $frames = if ($suite -in @('title_render','trailer_render')) { 3600 } else { 1200 }
            & $godot --path $PSScriptRoot --audio-driver Dummy --log-file $log --windowed --resolution 432x270 --max-fps 60 --quit-after $frames --rendering-method $CheckGraphics --script "res://tests/$script.gd" -- "--expected-renderer=$CheckGraphics"
        } elseif ($CheckJunctions) {
            & $godot --path $PSScriptRoot --audio-driver Dummy --log-file $log --windowed --resolution 800x450 --max-fps 60 --quit-after 240 --script res://tests/junctions.gd -- --check-junctions
        } elseif ($CheckPresentation) {
            & $godot --path $PSScriptRoot --audio-driver Dummy --log-file $log @display --disable-vsync --quit-after 240 --script res://tests/presentation.gd -- $screen
        } elseif ($suite -eq 'endurance' -and $SimulateLaps -gt 0) {
            & $godot @options --log-file $log --fixed-fps 60 --quit-after ($SimulateLaps * 7200 + 180) --script res://tests/endurance.gd -- '--simulation' "--laps=$SimulateLaps"
        } elseif ($suite -eq 'endurance') {
            & $godot --path $PSScriptRoot --audio-driver Dummy --log-file $log @display --max-fps 60 --quit-after ($DriveLaps * 10000) --script res://tests/endurance.gd -- "--laps=$DriveLaps" $screen
        } else {
            $frames = if ($suite -in @('races','rush','audio','dial_drive','records','witness_call')) { 900 } elseif ($suite -eq 'venues') { 420 } else { 240 }
            & $godot @options --log-file $log --max-fps 60 --quit-after $frames --rendering-method $method --script "res://tests/$script.gd" -- "--expected-renderer=$method"
        }
        $status = $LASTEXITCODE
        $output = Get-Content -LiteralPath $log -Raw
        if ($status -ne 0 -or $output -match '(?m)^(SCRIPT |SHADER )?ERROR:' -or
            $output -notmatch "(?m)^PASS $script\s*$") {
            $failed += $suite
            $reason = if ($status -ne 0) { "Godot exited with code $status" }
                elseif ($output -match '(?m)^(SCRIPT |SHADER )?ERROR:') { 'Engine reported an error' }
                else { "Missing PASS $script" }
            Write-Output "Gas City $suite test failed. $reason. See $log"
        }
    }
    if ($failed.Count) { throw "Failed tests $($failed -join ', '). Logs are in $run" }
    Write-Output "Passed $($suites.Count) Gas City test run(s). Test saves and logs are in $run"
} finally {
    if ($IsMacOS) {
        $env:HOME = $previousHome
        $env:CFFIXED_USER_HOME = $previousFixedHome
    } else {
        $env:APPDATA = $previousAppData
        $env:LOCALAPPDATA = $previousLocalAppData
    }
}
